(** Forthano -> [Cardano_ir] lowering: a symbolic stack interpreter.

    Straight-line juggling ([DUP]/[SWAP]/[ROT]/...) permutes entry
    references and emits zero IR nodes. [Pure_may_fail] results are
    immediately [ELet]-bound (strict ANF), so [DROP] cannot erase a
    runtime fault. [IF]/[CASE]/loops/folds/[fn_decl] returns pack the
    modified stack suffix ([k = 0 -> TUnit], [k = 1 -> direct],
    [k >= 2 -> synthetic TRecord] via [EMakeRecord]/[EProject],
    [Rep_sop]). Word inlining is gated on bottom-up expanded IR cost
    ([<= 64] inlines, else a shared [fn_decl] + [ECall] defeats
    [$2^{60}$] DAG bombs); hard budgets [max_ir_nodes] and
    [max_sym_steps] abort pathological programs, and Zarith constant
    folding is capped at 256 bits. No halt node anywhere: booleans are
    wrapped once at the root in [ERequire]. *)
open Forthano_ast
module Ck = Forthano_check
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module SC = Cabol_kernel.Script_context

let max_ir_nodes = 100_000
let max_sym_steps = 100_000
let inline_threshold = 32
let fold_bit_cap = 256

exception Fail of D.t list

type entry = {
  e_ir : IR.expr;
  e_ty : fty;
  e_wire : IR.ty;
  e_int : Z.t option;
  e_hex : bytes option;
}

type fold_ctx = { fc_elem_var : string; fc_elem_ty : fty; fc_mint : bool; fc_idx_var : string }

type lstate = {
  ls_data : entry list; (** bottom .. top *)
  ls_ret : entry list;
  ls_loops : string list; (** loop index vars, innermost first *)
  ls_folds : fold_ctx list;
}

type lctx = {
  ck : Ck.t;
  counter : int ref;
  steps : int ref;
  shared : string list ref;
  built_fns : (string, IR.fn_decl) Hashtbl.t;
  fn_order : string list ref;
  guard_memo : (fty, bool) Hashtbl.t;
  guards_on : bool;
}

let fail_diag code msg sp =
  raise
    (Fail
       [ D.error ~code ~message:msg ~primary:sp ~origin:D.Lowering
           ~language_id:"forthano" () ])

let fresh ctx prefix =
  incr ctx.counter;
  "frth_" ^ mangle_id prefix ^ "_" ^ string_of_int !(ctx.counter)

let step ctx sp =
  incr ctx.steps;
  if !(ctx.steps) > max_sym_steps then
    fail_diag "FRTH-E-SIZE" "symbolic lowering step budget exceeded (100000)" sp

let wire ctx ty = Ck.wire_ty_of ctx.ck ty

(** Erased top-level scalar wire: internal joins/calls/local binds use
    [TInt] for posix and [TBytes] for hash/asset scalars; strict wire
    types are kept only at datum/redeemer/params/DecodeData boundaries. *)
let scalar_wire ctx ty =
  match ty with
  | FPosix -> IR.TInt
  | FPkh | FPolicy | FScriptHash | FHash32 | FAsset -> IR.TBytes
  | _ -> wire ctx ty

let rec strict_no_ctx = function
  | FInt | FLov | FBps -> IR.TInt
  | FPosix -> IR.TPosixTime
  | FBool -> IR.TBool
  | FBytes -> IR.TBytes
  | FPkh | FPolicy | FScriptHash -> IR.THash28
  | FHash32 -> IR.THash32
  | FAsset -> IR.TAssetName
  | FData | FNamed _ -> IR.TOpaqueData
  | FUnit -> IR.TUnit
  | FList e -> IR.TList (strict_no_ctx e)
  | FMap (k, v) -> IR.TMap { key = strict_no_ctx k; value = strict_no_ctx v }

let ent ir ty =
  let e_wire =
    match ir with
    | IR.EInt _ -> IR.TInt
    | IR.EBytes _ -> IR.TBytes
    | IR.EBool _ -> IR.TBool
    | IR.EUnit _ -> IR.TUnit
    | IR.EMakeVariant (t, _, _, _) -> t
    | IR.EMakeRecord (t, _, _) -> t
    | _ -> strict_no_ctx ty
  in
  { e_ir = ir; e_ty = ty; e_wire; e_int = None; e_hex = None }

let with_wire e wt = { e with e_wire = wt }

let var_ent v ty sp = ent (IR.EVar (v, sp)) ty

let var_entw v ty wt sp = { (ent (IR.EVar (v, sp)) ty) with e_wire = wt }

(** Coerce an entry's IR expression to a target wire type across the
    posix/int and hash/bytes refinements (via Data round-trips). *)
let coerce_expr e target sp =
  if IR.equal_ty e.e_wire target then e.e_ir
  else
    match (e.e_wire, target) with
    | IR.TPosixTime, IR.TInt ->
        IR.EUnop (IR.UnIData, IR.EUnop (IR.IData, e.e_ir, sp), sp)
    | IR.TInt, IR.TPosixTime ->
        IR.EUnop (IR.DecodeData IR.TPosixTime, IR.EUnop (IR.IData, e.e_ir, sp), sp)
    | (IR.THash28 | IR.THash32 | IR.TAssetName), IR.TBytes ->
        IR.EUnop (IR.UnBData, IR.EUnop (IR.BData, e.e_ir, sp), sp)
    | IR.TBytes, (IR.THash28 | IR.THash32 | IR.TAssetName) ->
        IR.EUnop (IR.DecodeData target, IR.EUnop (IR.BData, e.e_ir, sp), sp)
    | _ -> e.e_ir

let relabel e ty = { e with e_ty = ty }

let with_ty e ty = { e with e_ty = ty }

let take_data st n sp what =
  let len = List.length st.ls_data in
  if len < n then
    fail_diag "FRTH-E-UNDERFLOW" (what ^ ": stack underflow in lowering") sp;
  let rec split k xs acc =
    if k = 0 then (List.rev xs, List.rev acc)
    else
      match xs with
      | [] -> (List.rev xs, List.rev acc)
      | x :: rest -> split (k - 1) rest (x :: acc)
  in
  let (base, taken_rev) = split n (List.rev st.ls_data) [] in
  (base, List.rev taken_rev)

let pop_entries _ctx st n sp what =
  let (base_data, taken) = take_data st n sp what in
  ({ st with ls_data = base_data }, taken)

let push_entries st entries = { st with ls_data = st.ls_data @ entries }

let pack_ty ctx ftys =
  match ftys with
  | [] -> IR.TUnit
  | [ t ] -> scalar_wire ctx t
  | _ ->
      let nm = fresh ctx "join" in
      IR.TRecord
        { name = nm; constr_tag = 0; arity = IR.Exact_arity;
          fields =
            List.mapi (fun i t -> ("frth" ^ string_of_int i, scalar_wire ctx t)) ftys }

let pack_expr _ctx pty entries sp =
  match entries with
  | [] -> IR.EUnit sp
  | [ e ] -> coerce_expr e pty sp
  | _ -> (
      match pty with
      | IR.TRecord r ->
          IR.EMakeRecord
            (pty, List.map2 (fun e (_, wt) -> coerce_expr e wt sp) entries r.fields, sp)
      | _ -> IR.EMakeRecord (pty, List.map (fun e -> e.e_ir) entries, sp))

(** [ELet]-bind each unpacked projection to a fresh atom. *)
let bind_unpacked ctx var ftys sp k =
  match ftys with
  | [] -> k []
  | [ t ] -> k [ var_entw var t (scalar_wire ctx t) sp ]
  | _ ->
      let rec go i ftys acc =
        match ftys with
        | [] -> k (List.rev acc)
        | t :: rest ->
            let fv = fresh ctx "p" in
            IR.ELet
              ( fv,
                scalar_wire ctx t,
                IR.EProject (IR.EVar (var, sp), i, sp),
                go (i + 1) rest (var_entw fv t (scalar_wire ctx t) sp :: acc),
                sp )
      in
      go 0 ftys []

(** Join packing never uses a type-based common prefix: a branch can
    modify a slot while preserving its type (e.g. incrementing a count
    accumulator), so packing by type compatibility would silently drop
    the modification. [IF]/[CASE] joins therefore pack the whole joined
    stack suffix ([p = 0] at every join site below). *)

let combined st = st.ls_data @ st.ls_ret

let split_combined st data_ftys combined_entries =
  let n = List.length data_ftys in
  let rec take k xs acc =
    if k = 0 then (List.rev acc, xs)
    else
      match xs with
      | [] -> (List.rev acc, [])
      | x :: rest -> take (k - 1) rest (x :: acc)
  in
  let (data, ret) = take n combined_entries [] in
  { st with ls_data = data; ls_ret = ret }

let bits_ok z = Z.numbits z <= fold_bit_cap

(* ---------- type-only simulation (for join packing) ---------- *)

type sslot = SS_ty of fty | SS_intlit | SS_hex of int

type sstate = {
  ss_stack : sslot list;
  ss_ret : sslot list;
  ss_loop : int;
  ss_folds : fty list;
}

let ss_to_fty_resolve a b : fty option =
  match (a, b) with
  | SS_ty x, SS_ty y -> if x = y then Some x else None
  | SS_intlit, SS_ty t | SS_ty t, SS_intlit ->
      if Ck.fty_is_intlike t then Some t else None
  | SS_hex _, SS_ty t | SS_ty t, SS_hex _ ->
      if Ck.fty_is_byteslike t then Some t else None
  | SS_intlit, SS_intlit -> Some FInt
  | SS_hex _, SS_hex _ -> Some FBytes
  | _ -> None

let ss_join_lists a b =
  if List.length a <> List.length b then None
  else
    let rec go acc = function
      | [], [] -> Some (List.rev acc)
      | x :: xs, y :: ys -> (
          match ss_to_fty_resolve x y with
          | Some t -> go (SS_ty t :: acc) (xs, ys)
          | None -> None)
      | _ -> None
    in
    match go [] (a, b) with Some xs -> Some xs | None -> None

let ss_pop st n =
  let rec take k xs acc =
    if k = 0 then (List.rev acc, xs)
    else
      match xs with
      | [] -> (List.rev acc, [])
      | x :: rest -> take (k - 1) rest (x :: acc)
  in
  let (taken_rev, rest_rev) = take n (List.rev st.ss_stack) [] in
  ({ st with ss_stack = List.rev rest_rev }, List.rev taken_rev)

let ss_push st slots = { st with ss_stack = st.ss_stack @ slots }

let intlike_ss_result a b =
  match (a, b) with
  | SS_intlit, SS_intlit -> SS_intlit
  | SS_intlit, SS_ty t | SS_ty t, SS_intlit -> SS_ty t
  | SS_ty t, _ -> SS_ty t
  | _ -> SS_ty FInt

let rec sim_seq ck st stmts =
  match st with
  | None -> None
  | Some s ->
      List.fold_left
        (fun acc stmt ->
          match acc with None -> None | Some cur -> sim_stmt ck cur stmt)
        (Some s) stmts

and sim_stmt ck st stmt =
  match stmt.s_node with
  | S_int _ -> Some (ss_push st [ SS_intlit ])
  | S_bool _ -> Some (ss_push st [ SS_ty FBool ])
  | S_bytes b -> Some (ss_push st [ SS_hex (Bytes.length b) ])
  | S_if { then_body; else_body } ->
      let (st_in, _) = ss_pop st 1 in
      let t_out = sim_seq ck (Some st_in) then_body in
      let e_out = sim_seq ck (Some st_in) else_body in
      sim_join_states t_out e_out
  | S_case { arms; default_body } -> sim_case ck st stmt arms default_body
  | S_do_loop { body; _ } ->
      let entry = { st with ss_loop = st.ss_loop + 1 } in
      let fuel = List.length entry.ss_stack + List.length entry.ss_ret + 1 in
      let rec iterate cur fuel =
        match sim_seq ck (Some cur) body with
        | None -> cur
        | Some out -> (
            let joined =
              match sim_join_states (Some cur) (Some out) with
              | Some j -> j
              | None -> cur
            in
            if
              fuel > 0
              && (joined.ss_stack <> cur.ss_stack || joined.ss_ret <> cur.ss_ret)
            then iterate joined (fuel - 1)
            else joined)
      in
      (match sim_seq ck (Some entry) body with
      | None -> Some st
      | Some out -> (
          let joined =
            match sim_join_states (Some entry) (Some out) with
            | Some j -> j
            | None -> entry
          in
          let joined =
            if
              joined.ss_stack <> entry.ss_stack
              || joined.ss_ret <> entry.ss_ret
            then iterate joined fuel
            else joined
          in
          Some { joined with ss_loop = st.ss_loop }))
  | S_fold { kind; body } ->
      let (acc, elem) =
        match kind with
        | Fold_tx_outputs | Fold_tx_inputs -> (st, FData)
        | Fold_tx_mint -> (st, FNamed "mint-entry")
        | Fold_list ->
            let (base, taken) = ss_pop st 1 in
            let elem =
              match taken with
              | [ SS_ty (FList e) ] -> e
              | _ -> FInt
            in
            (base, elem)
      in
      let entry = { acc with ss_folds = elem :: acc.ss_folds } in
      let fuel = List.length entry.ss_stack + List.length entry.ss_ret + 1 in
      let rec iterate cur fuel =
        match sim_seq ck (Some cur) body with
        | None -> cur
        | Some out -> (
            let joined =
              match sim_join_states (Some cur) (Some out) with
              | Some j -> j
              | None -> cur
            in
            if
              fuel > 0
              && (joined.ss_stack <> cur.ss_stack || joined.ss_ret <> cur.ss_ret)
            then iterate joined (fuel - 1)
            else joined)
      in
      (match sim_seq ck (Some entry) body with
      | None -> Some acc
      | Some out -> (
          let joined =
            match sim_join_states (Some entry) (Some out) with
            | Some j -> j
            | None -> entry
          in
          let joined =
            if
              joined.ss_stack <> entry.ss_stack
              || joined.ss_ret <> entry.ss_ret
            then iterate joined fuel
            else joined
          in
          Some { joined with ss_folds = acc.ss_folds }))
  | S_word w -> sim_word ck st w

and sim_join_states a b =
  match (a, b) with
  | None, x -> x
  | x, None -> x
  | Some x, Some y -> (
      match (ss_join_lists x.ss_stack y.ss_stack, ss_join_lists x.ss_ret y.ss_ret) with
      | Some stack, Some ret -> Some { x with ss_stack = stack; ss_ret = ret }
      | _ -> Some x)

and sim_case ck st _stmt arms default_body =
  let (st_base, scrut) = ss_pop st 1 in
  let ti =
    match scrut with
    | [ SS_ty (FNamed ln) ] -> Ck.find_type ck ln
    | _ -> None
  in
  match ti with
  | None -> Some st_base
  | Some ti ->
      let outs =
        List.filter_map
          (fun (a : Ck.arm_info) ->
            match
              List.find_opt (fun (n, _, _) -> lower n = a.Ck.ai_lower) arms
            with
            | Some (_, body, _) ->
                let payload =
                  List.map (fun (_, ft) -> SS_ty ft) a.Ck.ai_fields
                in
                sim_seq ck
                  (Some { st_base with ss_stack = st_base.ss_stack @ payload })
                  body
            | None -> (
                match default_body with
                | Some body -> sim_seq ck (Some st_base) body
                | None -> None))
          ti.Ck.ti_arms
      in
      (match outs with
      | [] -> None
      | first :: rest ->
          Some
            (List.fold_left
               (fun acc o ->
                 match sim_join_states (Some acc) (Some o) with
                 | Some j -> j
                 | None -> acc)
               first rest))

and sim_word ck st w =
  let ln = lower w in
  if ln = "error" then None
  else if ln = "verify" then let (s1, _) = ss_pop st 1 in Some s1
  else if ln = "i" then Some (ss_push st [ SS_ty FInt ])
  else if ln = "elem" then
    Some
      (ss_push st
         [ SS_ty (match st.ss_folds with e :: _ -> e | [] -> FData) ])
  else if ln = "idx" then Some (ss_push st [ SS_ty FInt ])
  else if ln = ">r" then
    let (s1, taken) = ss_pop st 1 in
    Some { s1 with ss_ret = s1.ss_ret @ taken }
  else if ln = "r>" then
    (match List.rev st.ss_ret with
    | [] -> Some (ss_push st [ SS_ty FInt ])
    | x :: rest ->
        Some
          (ss_push { st with ss_ret = List.rev rest } [ x ]))
  else if ln = "r@" then
    (match List.rev st.ss_ret with
    | [] -> Some (ss_push st [ SS_ty FInt ])
    | x :: _ -> Some (ss_push st [ x ]))
  else if Ck.is_juggling ln then Some (sim_juggling st ln)
  else if ln = "+" || ln = "-" || ln = "*" || ln = "/" || ln = "mod" then begin
    let (s1, taken) = ss_pop st 2 in
    let r =
      match taken with
      | [ a; b ] -> intlike_ss_result a b
      | _ -> SS_ty FInt
    in
    Some (ss_push s1 [ r ])
  end else if ln = "*/" then begin
    let (s1, taken) = ss_pop st 3 in
    let r =
      match taken with
      | [ a; _; _ ] -> (match a with SS_intlit -> SS_intlit | SS_ty t -> SS_ty t | SS_hex _ -> SS_ty FInt)
      | _ -> SS_ty FInt
    in
    Some (ss_push s1 [ r ])
  end else if
    ln = "<" || ln = ">" || ln = "<=" || ln = ">=" || ln = "=" || ln = "<>"
    || ln = "and" || ln = "or" || ln = "xor"
  then begin
    let (s1, _) = ss_pop st 2 in
    Some (ss_push s1 [ SS_ty FBool ])
  end else if ln = "0=" || ln = "invert" || ln = "not" then begin
    let (s1, _) = ss_pop st 1 in
    Some (ss_push s1 [ SS_ty FBool ])
  end else if starts_with ln ">" && String.length ln > 1 then begin
    let field_lower = String.sub ln 1 (String.length ln - 1) in
    let tos =
      match List.rev st.ss_stack with x :: _ -> x | [] -> SS_ty FInt
    in
    let ft =
      match tos with
      | SS_ty (FNamed rec_lower) ->
          (match
             List.find_opt (fun (r, _, _) -> r = rec_lower)
               (Ck.projection_candidates ck field_lower)
           with
          | Some (_, _, t) -> t
          | None -> FData)
      | _ -> FData
    in
    let (s1, _) = ss_pop st 1 in
    Some (ss_push s1 [ SS_ty ft ])
  end else if starts_with ln "decode-" then begin
    let plen = String.length "decode-" in
    let type_lower =
      if String.length ln <= plen then ""
      else String.sub ln plen (String.length ln - plen)
    in
    let (s1, _) = ss_pop st 1 in
    Some (ss_push s1 [ SS_ty (FNamed type_lower) ])
  end else
    match Ck.fixed_effect ck ln with
    | Some (ins, outs) ->
        let (s1, _) = ss_pop st (List.length ins) in
        Some (ss_push s1 (List.map (fun o -> SS_ty o) outs))
    | None -> Some st

and sim_juggling st ln =
  let pick n = ss_pop st n in
  match ln with
  | "dup" ->
      (match List.rev st.ss_stack with
      | x :: _ -> ss_push st [ x ]
      | [] -> st)
  | "drop" -> fst (pick 1)
  | "swap" ->
      let (b, t) = pick 2 in
      (match t with [ a; c ] -> ss_push b [ c; a ] | _ -> b)
  | "over" ->
      (match List.rev st.ss_stack with
      | _ :: x :: _ -> ss_push st [ x ]
      | _ -> st)
  | "rot" ->
      let (b, t) = pick 3 in
      (match t with [ a; c; d ] -> ss_push b [ c; d; a ] | _ -> b)
  | "-rot" ->
      let (b, t) = pick 3 in
      (match t with [ a; c; d ] -> ss_push b [ d; a; c ] | _ -> b)
  | "nip" ->
      let (b, t) = pick 2 in
      (match t with [ _; c ] -> ss_push b [ c ] | _ -> b)
  | "tuck" ->
      let (b, t) = pick 2 in
      (match t with [ a; c ] -> ss_push b [ c; a; c ] | _ -> b)
  | "2dup" ->
      let (_, t) = pick 2 in
      ss_push st t
  | "2drop" -> fst (pick 2)
  | "2swap" ->
      let (b, t) = pick 4 in
      (match t with [ a; c; d; e ] -> ss_push b [ d; e; a; c ] | _ -> b)
  | _ -> st

(* ---------- bottom-up expanded-cost analysis ---------- *)

let cap_cost n = if n > inline_threshold then inline_threshold + 1 else n

let prim_cost = function
  | "signed-by?" -> 6
  | "paid-to" | "paid-to-script" -> 8
  | "own-policy" -> 2
  | "int>lov" | "int>bps" -> 2
  | "dup" | "drop" | "swap" | "over" | "rot" | "-rot" | "nip" | "tuck"
  | "2dup" | "2drop" | "2swap" | "lov>int" | "bps>int" | "posix>int"
  | "int>posix" | "pkh>bytes" | "policy>bytes" | "asset>bytes"
  | "hash32>bytes" | "script-hash>bytes" | "bytes>pkh" ->
      0
  | _ -> 1

let rec seq_cost costs wd stmts =
  List.fold_left
    (fun acc stmt -> cap_cost (acc + stmt_cost costs wd stmt)) 0 stmts

and stmt_cost costs _wd stmt =
  match stmt.s_node with
  | S_int _ | S_bool _ | S_bytes _ -> 0
  | S_if { then_body; else_body } ->
      cap_cost (1 + seq_cost costs _wd then_body + seq_cost costs _wd else_body)
  | S_case { arms; default_body } ->
      let arm_cost =
        List.fold_left
          (fun a (_, b, _) -> cap_cost (a + seq_cost costs _wd b)) 0 arms
      in
      let def_cost =
        match default_body with
        | Some b -> seq_cost costs _wd b
        | None -> 0
      in
      cap_cost (1 + arm_cost + def_cost)
  | S_do_loop { body; _ } -> cap_cost (1 + seq_cost costs _wd body)
  | S_fold { body; _ } -> cap_cost (40 + seq_cost costs _wd body)
  | S_word w ->
      let ln = lower w in
      if ln = "error" then 1
      else if ln = "verify" then 2
      else if ln = "i" || ln = "elem" || ln = "idx" then 0
      else if ln = ">r" || ln = "r>" || ln = "r@" then 0
      else if Ck.is_juggling ln then 0
      else if starts_with ln ">" && String.length ln > 1 then 1
      else if starts_with ln "decode-" then 1
      else
        (match Hashtbl.find_opt costs ln with
        | Some c -> if c > inline_threshold then 1 else c
        | None -> prim_cost ln)

let compute_shared (ck : Ck.t) =
  let costs : (string, int) Hashtbl.t = Hashtbl.create 32 in
  List.iter
    (fun wd ->
      let c = seq_cost costs wd wd.wd_body in
      Hashtbl.replace costs wd.wd_lower c)
    ck.ck_prog.prog_words;
  List.filter
    (fun wd ->
      match Hashtbl.find_opt costs wd.wd_lower with
      | Some c -> c > inline_threshold
      | None -> false)
    ck.ck_prog.prog_words
  |> List.map (fun wd -> wd.wd_lower)

let fn_name_of ln = "frth_" ^ mangle_id ln

(* ---------- symbolic lowering ---------- *)

let scalar_preds _ctx ty var sp =
  let v = IR.EVar (var, sp) in
  let intz z = IR.EInt (z, sp) in
  match ty with
  | FLov ->
      Some
        (IR.EBinop (IR.And,
           IR.EBinop (IR.Gte, v, intz Z.zero, sp),
           IR.EBinop (IR.Lte, v, intz Ck.lovelace_max, sp), sp))
  | FBps ->
      Some
        (IR.EBinop (IR.And,
           IR.EBinop (IR.Gte, v, intz Z.zero, sp),
           IR.EBinop (IR.Lte, v, intz Ck.bps_max, sp), sp))
  | FPkh | FPolicy | FScriptHash ->
      Some
        (IR.EBinop (IR.Eq, IR.EUnop (IR.ByteLength, v, sp), intz (Z.of_int 28), sp))
  | FHash32 ->
      Some
        (IR.EBinop (IR.Eq, IR.EUnop (IR.ByteLength, v, sp), intz (Z.of_int 32), sp))
  | FAsset ->
      Some
        (IR.EBinop (IR.Lte, IR.EUnop (IR.ByteLength, v, sp), intz (Z.of_int 32), sp))
  | _ -> None

let dummy_sp ctx =
  { Cabol_backend.Diagnostic.filename = ctx.ck.ck_prog.prog_span.filename;
    line_start = 1; line_end = 1; col_start = 0; col_end = 0 }

let rec needs_guard ctx ty =
  match Hashtbl.find_opt ctx.guard_memo ty with
  | Some b -> b
  | None ->
      let b = needs_guard_go ctx ty in
      Hashtbl.replace ctx.guard_memo ty b;
      b

and needs_guard_go ctx ty =
  match scalar_preds ctx ty "" (dummy_sp ctx) with
  | Some _ -> true
  | None -> (
      match ty with
      | FNamed ln -> (
          match Ck.find_type ctx.ck ln with
          | None -> false
          | Some i -> (
              match i.Ck.ti_kind with
              | Record_kind ->
                  List.exists (fun (_, ft) -> needs_guard ctx ft) i.Ck.ti_fields
              | Variant_kind | Enum_kind ->
                  List.exists
                    (fun a ->
                      List.exists (fun (_, ft) -> needs_guard ctx ft) a.Ck.ai_fields)
                    i.Ck.ti_arms))
      | FList e -> needs_guard ctx e
      | FMap (k, v) -> needs_guard ctx k || needs_guard ctx v
      | _ -> false)

let rec guard_on_var ctx ty var sp rest =
  if not ctx.guards_on then rest
  else guard_on_var_inner ctx ty var sp rest

and guard_on_var_inner ctx ty var sp rest =
  step ctx sp;
  let rest =
    match scalar_preds ctx ty var sp with
    | Some pred ->
        let u = fresh ctx "ing" in
        IR.ELet (u, IR.TUnit, IR.ERequire (pred, sp), rest, sp)
    | None -> rest
  in
  match ty with
  | FNamed ln -> (
      match Ck.find_type ctx.ck ln with
      | None -> rest
      | Some i -> (
          match i.Ck.ti_kind with
          | Record_kind ->
              List.fold_right
                (fun (idx, (fn, ft)) rest ->
                  let fe = IR.EProject (IR.EVar (var, sp), idx, sp) in
                  let _ = fn in
                  guard_on_expr ctx ft fe sp rest)
                (List.mapi (fun idx pair -> (idx, pair)) i.Ck.ti_fields) rest
          | Variant_kind | Enum_kind ->
              let any_needed =
                List.exists
                  (fun a ->
                    List.exists (fun (_, ft) -> needs_guard ctx ft) a.Ck.ai_fields)
                  i.Ck.ti_arms
              in
              if not any_needed then rest
              else
                (* Sequenced ONCE as TUnit: each arm guards its payload
                   and returns unit; [rest] (the validator body) appears
                   exactly once after the match, never duplicated per
                   arm. *)
                let arms =
                  List.map
                    (fun (a : Ck.arm_info) ->
                      let binders =
                        List.map
                          (fun (fn, ft) -> (fresh ctx ("ing_" ^ fn ^ "_"), wire ctx ft))
                          a.Ck.ai_fields
                      in
                      let body =
                        List.fold_right2
                          (fun (v, _) (_, ft) ->
                            guard_on_var ctx ft v sp)
                          binders a.Ck.ai_fields (IR.EUnit sp)
                      in
                      { IR.arm_tag = a.Ck.ai_tag; binders; arm_body = body })
                    i.Ck.ti_arms
                in
                let u = fresh ctx "ing" in
                IR.ELet
                  (u, IR.TUnit, IR.EMatchVariant (IR.EVar (var, sp), arms, sp),
                   rest, sp)))
  | FList elem ->
      if not (needs_guard ctx elem) then rest
      else (
        match scalar_preds ctx elem "" sp with
        | Some _ ->
            let acc = fresh ctx "ingacc" and el = fresh ctx "ingel" and ix = fresh ctx "ingix" in
            let pred = scalar_preds ctx elem el sp in
            let body =
              match pred with
              | Some p -> IR.EBinop (IR.And, IR.EVar (acc, sp), p, sp)
              | None -> IR.EVar (acc, sp)
            in
            let fold =
              IR.EFold ({ IR.fold_coll = IR.UserList (IR.EVar (var, sp));
                          fold_acc_ty = IR.TBool;
                          fold_acc_init = IR.EBool (true, sp); fold_acc = acc;
                          fold_elem = el; fold_index = ix; fold_pred = None;
                          fold_body = body }, sp)
            in
            let u = fresh ctx "ing" in
            IR.ELet (u, IR.TUnit, IR.ERequire (fold, sp), rest, sp)
        | None ->
            (* Container element (record/variant/list/map): guard each
               element inside the fold; guards reject fail-closed, the
               accumulated bool is discarded. *)
            let acc = fresh ctx "ingacc" and el = fresh ctx "ingel" and ix = fresh ctx "ingix" in
            let body = guard_on_var ctx elem el sp (IR.EVar (acc, sp)) in
            let fold =
              IR.EFold ({ IR.fold_coll = IR.UserList (IR.EVar (var, sp));
                          fold_acc_ty = IR.TBool;
                          fold_acc_init = IR.EBool (true, sp); fold_acc = acc;
                          fold_elem = el; fold_index = ix; fold_pred = None;
                          fold_body = body }, sp)
            in
            let fv = fresh ctx "ingv" in
            IR.ELet (fv, IR.TBool, fold, rest, sp))
  | FMap (kt, vt) ->
      if not (needs_guard ctx kt || needs_guard ctx vt) then rest
      else
        let acc = fresh ctx "ingacc" and el = fresh ctx "ingel" and ix = fresh ctx "ingix" in
        let body0 = IR.EVar (acc, sp) in
        let body1 =
          if needs_guard ctx vt then
            guard_on_expr ctx vt (IR.EProject (IR.EVar (el, sp), 1, sp)) sp body0
          else body0
        in
        let body =
          if needs_guard ctx kt then
            guard_on_expr ctx kt (IR.EProject (IR.EVar (el, sp), 0, sp)) sp body1
          else body1
        in
        let fold =
          IR.EFold ({ IR.fold_coll = IR.UserList (IR.EVar (var, sp));
                      fold_acc_ty = IR.TBool;
                      fold_acc_init = IR.EBool (true, sp); fold_acc = acc;
                      fold_elem = el; fold_index = ix; fold_pred = None;
                      fold_body = body }, sp)
        in
        let fv = fresh ctx "ingv" in
        IR.ELet (fv, IR.TBool, fold, rest, sp)
  | _ -> rest

and guard_on_expr ctx ty expr sp rest =
  if not ctx.guards_on || not (needs_guard ctx ty) then rest
  else
    match expr with
    | IR.EVar (v, _) -> guard_on_var ctx ty v sp rest
    | _ ->
        let tmp = fresh ctx "ingv" in
        IR.ELet (tmp, wire ctx ty, expr, guard_on_var ctx ty tmp sp rest, sp)


(** Join-prefix trimming: bottom suffix slots whose entries are
    identical in every arm (same IR term incl. spans, same nominal
    types) need not be packed through the join record at all; the
    pre-branch entry already carries the value. [rewrite_packed_join]
    drops those fields from the per-arm pack records (identified by
    their unique fresh record type). *)
let entry_eq a b =
  a.e_ty = b.e_ty && a.e_wire = b.e_wire && a.e_ir = b.e_ir
  && a.e_int = b.e_int && a.e_hex = b.e_hex

let common_prefix_len entry_lists =
  match entry_lists with
  | [] -> 0
  | first :: rest ->
      let n = List.length first in
      let rec go i =
        if i >= n then n
        else if
          List.for_all
            (fun l -> match List.nth_opt l i with Some e -> entry_eq e (List.nth first i) | None -> false)
            rest
        then go (i + 1)
        else i
      in
      go 0

let join_trim_segment ctx suffix_len joined_combined p st_suffix suffix_lists =
  if suffix_len < 2 then None
  else begin
    (* Bottom trim keeps only slots whose arm values are still the
       pre-branch entries at the same index; top trim additionally
       requires stack lengths to line up exactly. *)
    let q0_raw = common_prefix_len suffix_lists in
    let q0 =
      let rec go i =
        if i >= q0_raw then q0_raw
        else
          match List.nth_opt st_suffix i with
          | Some se
            when List.for_all
                   (fun l ->
                     match List.nth_opt l i with
                     | Some e -> entry_eq e se
                     | None -> false)
                   suffix_lists ->
              go (i + 1)
          | _ -> i
      in
      go 0
    in
    let first = List.hd suffix_lists in
    let lengths_ok =
      List.length st_suffix = suffix_len
      && List.for_all (fun l -> List.length l = suffix_len) suffix_lists
    in
    let max_t = if lengths_ok then suffix_len - q0 else 0 in
    let rec trailing t =
      if t >= max_t then max_t
      else if
        List.for_all
          (fun l ->
            entry_eq
              (List.nth l (List.length l - 1 - t))
              (List.nth first (List.length first - 1 - t))
            && entry_eq
                 (List.nth l (List.length l - 1 - t))
                 (List.nth st_suffix (List.length st_suffix - 1 - t)))
          suffix_lists
      then trailing (t + 1)
      else t
    in
    let q = ref q0 and tt = ref (trailing 0) in
    let wire_ok qi =
      let want = scalar_wire ctx (List.nth joined_combined (p + qi)) in
      List.for_all
        (fun l ->
          match List.nth_opt l qi with
          | Some e -> e.e_wire = want
          | None -> false)
        suffix_lists
    in
    while suffix_len - !q - !tt = 1 && not (wire_ok !q) do
      if !tt > 0 then tt := !tt - 1
      else if !q > 0 then q := !q - 1
      else tt := max_t + 1 (* unreachable: seg_len = suffix_len >= 2 *)
    done;
    if !q = 0 && !tt = 0 then None else Some (!q, suffix_len - !q - !tt)
  end

let rewrite_packed_join target_ty new_ty drop_n take_n =
  let rec rw_proj2 p =
    match p with
    | IR.OutPaysPkh e -> IR.OutPaysPkh (rw e)
    | IR.OutPaysScript e -> IR.OutPaysScript (rw e)
    | IR.OutAsset { policy; token } ->
        IR.OutAsset { policy = rw policy; token = rw token }
    | q -> q
  and rw_coll = function
    | IR.UserList e -> IR.UserList (rw e)
    | c -> c
  and rw e =
    match e with
    | IR.EMakeRecord (t, fields, sp) when t = target_ty -> begin
        let fields' =
          List.map rw (List.take take_n (List.drop drop_n fields))
        in
        match new_ty with
        | IR.TUnit -> IR.EUnit sp
        | IR.TRecord _ -> IR.EMakeRecord (new_ty, fields', sp)
        | _ -> (match fields' with [ f ] -> f | _ -> IR.EMakeRecord (new_ty, fields', sp))
      end
    | IR.EMakeRecord (t, fields, sp) -> IR.EMakeRecord (t, List.map rw fields, sp)
    | IR.ELet (v, t, a, b, sp) -> IR.ELet (v, t, rw a, rw b, sp)
    | IR.ECall (f, args, sp) -> IR.ECall (f, List.map rw args, sp)
    | IR.EUnop (op, a, sp) -> IR.EUnop (op, rw a, sp)
    | IR.EBinop (op, a, b, sp) -> IR.EBinop (op, rw a, rw b, sp)
    | IR.ETernop (op, a, b, c, sp) -> IR.ETernop (op, rw a, rw b, rw c, sp)
    | IR.EIf (a, b, c, sp) -> IR.EIf (rw a, rw b, rw c, sp)
    | IR.EDispatch (arms, sp) ->
        IR.EDispatch
          (List.map
             (fun a -> { a with IR.dispatch_body = rw a.IR.dispatch_body })
             arms,
           sp)
    | IR.EProject (a, i, sp) -> IR.EProject (rw a, i, sp)
    | IR.EMakeVariant (t, tag, args, sp) -> IR.EMakeVariant (t, tag, List.map rw args, sp)
    | IR.EMatchVariant (a, arms, sp) ->
        IR.EMatchVariant
          ( rw a,
            List.map (fun a -> { a with IR.arm_body = rw a.IR.arm_body }) arms,
            sp )
    | IR.ETxInProj (IR.InTxOut p, a, sp) -> IR.ETxInProj (IR.InTxOut (rw_proj2 p), rw a, sp)
    | IR.ETxInProj (p, a, sp) -> IR.ETxInProj (p, rw a, sp)
    | IR.ETxOutProj (p, a, sp) -> IR.ETxOutProj (rw_proj2 p, rw a, sp)
    | IR.ETxDatumLookup (a, _sp) | IR.ETxRedeemerLookup (a, _sp)
    | IR.EListRev (a, _sp) | IR.EListLen (a, _sp) | IR.EDataKind (a, _sp)
    | IR.EMapKeys (a, _sp) | IR.EMapEntries (a, _sp) | IR.EWithdrawOf (a, _sp)
    | IR.EValueLovelace (a, _sp) | IR.ERequire (a, _sp) | IR.EHalt (a, _sp) ->
        (match e with
         | IR.ETxDatumLookup (_, s) -> IR.ETxDatumLookup (rw a, s)
         | IR.ETxRedeemerLookup (_, s) -> IR.ETxRedeemerLookup (rw a, s)
         | IR.EListRev (_, s) -> IR.EListRev (rw a, s)
         | IR.EListLen (_, s) -> IR.EListLen (rw a, s)
         | IR.EDataKind (_, s) -> IR.EDataKind (rw a, s)
         | IR.EMapKeys (_, s) -> IR.EMapKeys (rw a, s)
         | IR.EMapEntries (_, s) -> IR.EMapEntries (rw a, s)
         | IR.EWithdrawOf (_, s) -> IR.EWithdrawOf (rw a, s)
         | IR.EValueLovelace (_, s) -> IR.EValueLovelace (rw a, s)
         | IR.ERequire (_, s) -> IR.ERequire (rw a, s)
         | IR.EHalt (_, s) -> IR.EHalt (rw a, s)
         | _ -> assert false)
    | IR.EListCons (a, b, sp) -> IR.EListCons (rw a, rw b, sp)
    | IR.EListAt (a, b, sp) -> IR.EListAt (rw a, rw b, sp)
    | IR.EMapAt (a, b, sp) -> IR.EMapAt (rw a, rw b, sp)
    | IR.EMintQty (a, b, sp) -> IR.EMintQty (rw a, rw b, sp)
    | IR.EListMem (a, b, sp) -> IR.EListMem (rw a, rw b, sp)
    | IR.EMapLookup (a, b, sp) -> IR.EMapLookup (rw a, rw b, sp)
    | IR.EValueQty (a, b, c, sp) -> IR.EValueQty (rw a, rw b, rw c, sp)
    | IR.EFold (s, sp) ->
        IR.EFold
          ( { s with
              IR.fold_coll = rw_coll s.IR.fold_coll;
              fold_acc_init = rw s.IR.fold_acc_init;
              fold_pred = Option.map rw s.IR.fold_pred;
              fold_body = rw s.IR.fold_body },
            sp )
    | IR.EFindUnique (s, sp) ->
        IR.EFindUnique
          ( { s with
              find_coll = rw_coll s.IR.find_coll;
              find_pred = rw s.IR.find_pred;
              find_body = rw s.IR.find_body },
            sp )
    | IR.EForRange (s, sp) ->
        IR.EForRange
          ( { s with
              for_lo = rw s.IR.for_lo;
              for_hi = rw s.IR.for_hi;
              for_acc_init = rw s.IR.for_acc_init;
              for_stop = Option.map rw s.IR.for_stop;
              for_body = rw s.IR.for_body },
            sp )
    | IR.EMapFold (s, sp) ->
        IR.EMapFold
          ( { s with
              map_fold_map = rw s.IR.map_fold_map;
              map_fold_acc_init = rw s.IR.map_fold_acc_init;
              map_fold_body = rw s.IR.map_fold_body },
            sp )
    | IR.EMatchList (s, sp) ->
        IR.EMatchList
          ( { s with
              ml_list = rw s.IR.ml_list;
              ml_nil = rw s.IR.ml_nil;
              ml_cons = rw s.IR.ml_cons },
            sp )
    | IR.EFoldTree (s, sp) ->
        IR.EFoldTree
          ( { s with
              ft_root = rw s.IR.ft_root;
              ft_arms =
                List.map
                  (fun a -> { a with IR.ta_body = rw a.IR.ta_body })
                  s.IR.ft_arms },
            sp )
    | IR.EFence (f, a, sp) -> IR.EFence (f, rw a, sp)
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
    | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
    | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _
    | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _ | IR.ETxCerts _
    | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _ | IR.ETxInputs _
    | IR.ETxRefInputs _ | IR.ETxOutputs _ | IR.ETxSignatories _
    | IR.ETxRedeemers _ | IR.ETxDatums _ | IR.ETxWithdrawals _
    | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.EReject _ -> e
  in
  rw

let rec lower_seq ctx ~rej_ty st stmts k =
  match stmts with
  | [] -> k st
  | stmt :: rest ->
      step ctx stmt.s_span;
      lower_stmt ctx ~rej_ty st stmt (fun st2 ->
          lower_seq ctx ~rej_ty st2 rest k)

and lower_stmt ctx ~rej_ty st stmt k =
  match stmt.s_node with
  | S_int z ->
      k (push_entries st [ { (ent (IR.EInt (z, stmt.s_span)) FInt) with e_int = Some z } ])
  | S_bool b ->
      k (push_entries st [ ent (IR.EBool (b, stmt.s_span)) FBool ])
  | S_bytes b ->
      k (push_entries st [ { (ent (IR.EBytes (b, stmt.s_span)) FBytes) with e_hex = Some b } ])
  | S_word w -> lower_word ctx ~rej_ty st w stmt.s_span k
  | S_if { then_body; else_body } ->
      lower_if ctx ~rej_ty st stmt then_body else_body k
  | S_case { arms; default_body } ->
      lower_case ctx ~rej_ty st stmt arms default_body k
  | S_do_loop { limit; body } -> lower_do ctx ~rej_ty st stmt limit body k
  | S_fold { kind; body } -> lower_fold ctx ~rej_ty st stmt kind body k

and emit_op ctx ~mayfail:_ expr template st_after sp k =
  (* Strict ANF: every runtime op result is ELet-bound to a fresh
     variable, so stack entries are always atoms (variables/literals)
     and DUP/inlining can never duplicate a subtree.  Without this,
     sequential composition of doubling words squares the IR tree at
     every level (the $2^{60}$ DAG bomb becomes doubly exponential).
     Binding also preserves Pure_may_fail faults under DROP. *)
  let v = fresh ctx "v" in
  IR.ELet
    ( v,
      template.e_wire,
      expr,
      k
        (push_entries st_after
           [ { template with
               e_ir = IR.EVar (v, sp); e_int = None; e_hex = None } ]),
      sp )

and finish_join ctx packed_ty join_expr suffix_ftys joined_combined p
    joined_data st_in sp k =
  let prefix =
    List.mapi
      (fun i e -> with_ty e (List.nth joined_combined i))
      (List.filteri (fun i _ -> i < p) (combined st_in))
  in
  let tail =
    List.mapi
      (fun i e -> with_ty e (List.nth joined_combined i))
      (List.filteri
         (fun i _ ->
           i >= p + List.length suffix_ftys
           && i < List.length joined_combined)
         (combined st_in))
  in
  match suffix_ftys with
  | [] ->
      let u = fresh ctx "joinu" in
      let new_state = split_combined st_in joined_data (prefix @ tail) in
      IR.ELet (u, IR.TUnit, join_expr, k new_state, sp)
  | _ ->
      let v = fresh ctx "join" in
      IR.ELet
        ( v,
          packed_ty,
          join_expr,
          bind_unpacked ctx v suffix_ftys sp (fun unpacked ->
              k (split_combined st_in joined_data (prefix @ unpacked @ tail))),
          sp )

and lower_if ctx ~rej_ty st stmt then_body else_body k =
  let sp = stmt.s_span in
  let (st_in, conds) = pop_entries ctx st 1 sp "IF" in
  let cond = List.hd conds in
  let init = sim_initial ctx st_in in
  let all_diverge =
    sim_seq ctx.ck (Some init) then_body = None
    && sim_seq ctx.ck (Some init) else_body = None
  in
  if all_diverge then begin
    let dummy_cont _ = IR.EReject (rej_ty, "forthano: ERROR", sp) in
    let then_expr = lower_seq ctx ~rej_ty st_in then_body dummy_cont in
    let else_expr = lower_seq ctx ~rej_ty st_in else_body dummy_cont in
    IR.EIf (cond.e_ir, then_expr, else_expr, sp)
  end else begin
    let joined_data, joined_ret = joined_out_types ctx st_in then_body else_body in
    let joined_combined = joined_data @ joined_ret in
    let p = 0 in
    let suffix_ftys = List.drop p joined_combined in
    let packed_ty = pack_ty ctx suffix_ftys in
    let cap_t = ref None and cap_e = ref None in
    let mk_cont cap out_st =
      cap := Some (combined out_st);
      pack_expr ctx packed_ty (List.drop p (combined out_st)) sp
    in
    let then_expr = lower_seq ctx ~rej_ty:packed_ty st_in then_body (mk_cont cap_t) in
    let else_expr = lower_seq ctx ~rej_ty:packed_ty st_in else_body (mk_cont cap_e) in
    let fallback () =
      let join_expr = IR.EIf (cond.e_ir, then_expr, else_expr, sp) in
      finish_join ctx packed_ty join_expr suffix_ftys joined_combined p
        joined_data st_in sp k
    in
    (match !cap_t, !cap_e with
     | Some te, Some ee ->
         let suffixes = [ List.drop p te; List.drop p ee ] in
         (match
            join_trim_segment ctx (List.length suffix_ftys) joined_combined p
              (List.drop p (combined st_in)) suffixes
          with
          | None -> fallback ()
          | Some (q, seg_len) ->
              let suffix' =
                List.take seg_len (List.drop q suffix_ftys)
              in
              let packed_ty' = pack_ty ctx suffix' in
              let rw = rewrite_packed_join packed_ty packed_ty' q seg_len in
              let join_expr =
                IR.EIf (cond.e_ir, rw then_expr, rw else_expr, sp)
              in
              finish_join ctx packed_ty' join_expr suffix' joined_combined
                (p + q) joined_data st_in sp k)
     | _ -> fallback ())
  end

and slots_to_ftys slots =
  List.map
    (function SS_ty t -> t | SS_intlit -> FInt | SS_hex _ -> FBytes)
    slots

and sim_initial _ctx st =
  let to_sslot (e : entry) =
    match (e.e_int, e.e_hex) with
    | Some _, _ -> SS_intlit
    | None, Some b -> SS_hex (Bytes.length b)
    | None, None -> SS_ty e.e_ty
  in
  { ss_stack = List.map to_sslot st.ls_data;
    ss_ret = List.map to_sslot st.ls_ret;
    ss_loop = List.length st.ls_loops;
    ss_folds = List.map (fun f -> f.fc_elem_ty) st.ls_folds }

and sim_joined ctx st bodies =
  let init = sim_initial ctx st in
  let outs =
    List.filter_map (fun b -> sim_seq ctx.ck (Some init) b) bodies
  in
  match outs with
  | [] -> (List.map (fun e -> e.e_ty) st.ls_data, List.map (fun e -> e.e_ty) st.ls_ret)
  | first :: rest ->
      let joined =
        List.fold_left
          (fun acc o ->
            match sim_join_states (Some acc) (Some o) with
            | Some j -> j
            | None -> acc)
          first rest
      in
      (slots_to_ftys joined.ss_stack, slots_to_ftys joined.ss_ret)

and joined_out_types ctx st_in then_body else_body =
  sim_joined ctx st_in [ then_body; else_body ]

and lower_case ctx ~rej_ty st stmt arms default_body k =
  let sp = stmt.s_span in
  let (st_base, scrut_l) = pop_entries ctx st 1 sp "CASE" in
  let scrut = List.hd scrut_l in
  let ti =
    match scrut.e_ty with
    | FNamed ln -> Ck.find_type ctx.ck ln
    | _ -> None
  in
  match ti with
  | None ->
      fail_diag "FRTH-E-CASE" "CASE scrutinee has no variant type in lowering" sp
  | Some ti ->
      let explicit_body al =
        match List.find_opt (fun (n, _, _) -> lower n = al) arms with
        | Some (_, b, _) -> Some b
        | None -> None
      in
      (* Joined output types: explicit arms get payloads; the default
         body runs on the base stack without any payload. *)
      let sim_outs =
        let init = sim_initial ctx st_base in
        List.filter_map
          (fun (a : Ck.arm_info) ->
            match explicit_body a.Ck.ai_lower with
            | Some b ->
                let payload =
                  List.map (fun (_, ft) -> SS_ty ft) a.Ck.ai_fields
                in
                sim_seq ctx.ck
                  (Some { init with ss_stack = init.ss_stack @ payload }) b
            | None -> (
                match default_body with
                | Some b -> sim_seq ctx.ck (Some init) b
                | None -> None))
          ti.Ck.ti_arms
      in
      let all_diverge = sim_outs = [] in
      let joined_data, joined_ret =
        match sim_outs with
        | [] ->
            (List.map (fun e -> e.e_ty) st_base.ls_data,
             List.map (fun e -> e.e_ty) st_base.ls_ret)
        | first :: rest ->
            let joined =
              List.fold_left
                (fun acc o ->
                  match sim_join_states (Some acc) (Some o) with
                  | Some j -> j
                  | None -> acc)
                first rest
            in
            (slots_to_ftys joined.ss_stack, slots_to_ftys joined.ss_ret)
      in
      let joined_combined = joined_data @ joined_ret in
      let p = 0 in
      let suffix_ftys = List.drop p joined_combined in
      let packed_ty = pack_ty ctx suffix_ftys in
      let arm_rej_ty = if all_diverge then rej_ty else packed_ty in
      let caps = ref [] in
      let pack_cont out_st =
        if all_diverge then IR.EReject (rej_ty, "forthano: ERROR", sp)
        else begin
          caps := List.drop p (combined out_st) :: !caps;
          pack_expr ctx packed_ty (List.drop p (combined out_st)) sp
        end
      in
      let ir_arms =
        List.map
          (fun (a : Ck.arm_info) ->
            let binders =
              List.map
                (fun (fn, ft) ->
                  (fresh ctx ("case_" ^ fn ^ "_"), wire ctx ft))
                a.Ck.ai_fields
            in
            let binder_vars = List.map fst binders in
            let body =
              match explicit_body a.Ck.ai_lower with
              | Some b ->
                  let arm_state =
                    { st_base with
                      ls_data =
                        st_base.ls_data
                        @ List.map2
                            (fun v (_, ft) -> var_entw v ft (wire ctx ft) sp)
                            binder_vars a.Ck.ai_fields }
                  in
                  lower_seq ctx ~rej_ty:arm_rej_ty arm_state b pack_cont
              | None -> (
                  match default_body with
                  | Some b ->
                      lower_seq ctx ~rej_ty:arm_rej_ty st_base b pack_cont
                  | None ->
                      IR.EReject (arm_rej_ty, "forthano: uncovered CASE arm", sp))
            in
            { IR.arm_tag = a.Ck.ai_tag; binders; arm_body = body })
          ti.Ck.ti_arms
      in
      let match_expr = IR.EMatchVariant (scrut.e_ir, ir_arms, sp) in
      if all_diverge then match_expr
      else begin
        let caps = List.rev !caps in
        if List.length caps <> List.length ir_arms then
          finish_join ctx packed_ty match_expr suffix_ftys joined_combined p
            joined_data st_base sp k
        else begin
          (match
             join_trim_segment ctx (List.length suffix_ftys) joined_combined p
               (List.drop p (combined st_base)) caps
           with
           | None ->
               finish_join ctx packed_ty match_expr suffix_ftys
                 joined_combined p joined_data st_base sp k
           | Some (q, seg_len) ->
               let suffix' =
                 List.take seg_len (List.drop q suffix_ftys)
               in
               let packed_ty' = pack_ty ctx suffix' in
               let rw =
                 rewrite_packed_join packed_ty packed_ty' q seg_len
               in
               let ir_arms' =
                 List.map
                   (fun a -> { a with IR.arm_body = rw a.IR.arm_body })
                   ir_arms
               in
               let match_expr' =
                 IR.EMatchVariant (scrut.e_ir, ir_arms', sp)
               in
               finish_join ctx packed_ty' match_expr' suffix' joined_combined
                 (p + q) joined_data st_base sp k)
        end
      end

and lower_do ctx ~rej_ty:_ st stmt limit body k =
  let sp = stmt.s_span in
  let (limit_expr, bound) =
    match limit with
    | Lit_limit z ->
        let b =
          if Z.compare z Z.one < 0 then 1
          else if Z.compare z (Z.of_int 4096) > 0 then 4096
          else Z.to_int z
        in
        (IR.EInt (z, sp), b)
    | Param_limit (wn, _) -> (IR.EVar (lower wn, sp), 4096)
  in
  let acc_entries = combined st in
  let acc_ftys = List.map (fun e -> e.e_ty) acc_entries in
  let packed_ty = pack_ty ctx acc_ftys in
  let acc_var = fresh ctx "acc" in
  let idx_var = fresh ctx "idx" in
  let pack_cont out_st =
    pack_expr ctx packed_ty (combined out_st) sp
  in
  let body_expr =
    bind_unpacked ctx acc_var acc_ftys sp (fun entries ->
        let unpacked =
          split_combined st (List.map (fun e -> e.e_ty) st.ls_data) entries
        in
        let body_state = { unpacked with ls_loops = idx_var :: st.ls_loops } in
        lower_seq ctx ~rej_ty:packed_ty body_state body pack_cont)
  in
  let range_expr =
    IR.EForRange
      ({ IR.for_lo = IR.EInt (Z.zero, sp); for_hi = limit_expr;
         for_bound = bound; for_acc_ty = packed_ty;
         for_acc_init = pack_expr ctx packed_ty acc_entries sp;
         for_acc = acc_var; for_index = idx_var; for_stop = None;
         for_body = body_expr }, sp)
  in
  finish_packed ctx packed_ty range_expr acc_ftys
    (List.map (fun e -> e.e_ty) st.ls_data) st sp k

and lower_fold ctx ~rej_ty:_ st stmt kind body k =
  let sp = stmt.s_span in
  let (acc_st, coll, elem_ty, is_mint) =
    match kind with
    | Fold_tx_outputs -> (st, IR.TxOutputs, FData, false)
    | Fold_tx_inputs -> (st, IR.TxInputs, FData, false)
    | Fold_tx_mint -> (st, IR.TxMintFlattened, FNamed "mint-entry", true)
    | Fold_list ->
        let (base, taken) = pop_entries ctx st 1 sp "FOLD-LIST" in
        let list_e = List.hd taken in
        let elem =
          match list_e.e_ty with FList e -> e | _ -> FData
        in
        (base, IR.UserList list_e.e_ir, elem, false)
  in
  let coll =
    match kind with
    | Fold_list -> coll
    | Fold_tx_outputs | Fold_tx_inputs | Fold_tx_mint -> coll
  in
  let acc_entries = combined acc_st in
  let acc_ftys = List.map (fun e -> e.e_ty) acc_entries in
  let packed_ty = pack_ty ctx acc_ftys in
  let acc_var = fresh ctx "facc" in
  let elem_var = fresh ctx "felem" in
  let idx_var = fresh ctx "fidx" in
  let pack_cont out_st = pack_expr ctx packed_ty (combined out_st) sp in
  (* Mint folds: decode the flattened entry ONCE per iteration and
     share it across every [ELEM] use (previously each [ELEM]
     re-emitted a full [DecodeData] of the entry record). *)
  let mint_dec_var = if is_mint then Some (fresh ctx "mdec") else None in
  let body_expr =
    bind_unpacked ctx acc_var acc_ftys sp (fun entries ->
        let unpacked =
          split_combined acc_st
            (List.map (fun e -> e.e_ty) acc_st.ls_data) entries
        in
        let (elem_for_body, mint_flag) =
          match mint_dec_var with
          | Some d -> (d, false)
          | None -> (elem_var, is_mint)
        in
        let body_state =
          { unpacked with
            ls_folds =
              { fc_elem_var = elem_for_body; fc_elem_ty = elem_ty; fc_mint = mint_flag;
                fc_idx_var = idx_var }
              :: acc_st.ls_folds }
        in
        lower_seq ctx ~rej_ty:packed_ty body_state body pack_cont)
  in
  let body_expr =
    match mint_dec_var with
    | None -> body_expr
    | Some d ->
        let mint_wire = wire ctx elem_ty in
        IR.ELet
          ( d, mint_wire,
            IR.EUnop (IR.DecodeData mint_wire, IR.EVar (elem_var, sp), sp),
            body_expr, sp )
  in
  let fold_expr =
    IR.EFold
      ({ IR.fold_coll = coll; fold_acc_ty = packed_ty;
         fold_acc_init = pack_expr ctx packed_ty acc_entries sp;
         fold_acc = acc_var; fold_elem = elem_var; fold_index = idx_var;
         fold_pred = None; fold_body = body_expr }, sp)
  in
  finish_packed ctx packed_ty fold_expr acc_ftys
    (List.map (fun e -> e.e_ty) acc_st.ls_data) acc_st sp k

and finish_packed ctx packed_ty expr ftys data_ftys base_st sp k =
  match ftys with
  | [] ->
      let u = fresh ctx "u" in
      IR.ELet (u, IR.TUnit, expr, k base_st, sp)
  | _ ->
      let v = fresh ctx "res" in
      IR.ELet
        ( v,
          packed_ty,
          expr,
          bind_unpacked ctx v ftys sp (fun entries ->
              k (split_combined base_st data_ftys entries)),
          sp )

and lower_word ctx ~rej_ty st w sp k =
  let ln = lower w in
  let what = String.uppercase_ascii w in
  if ln = "error" then IR.EReject (rej_ty, "forthano: ERROR", sp)
  else if ln = "verify" then begin
    let (st1, taken) = pop_entries ctx st 1 sp "VERIFY" in
    let b = List.hd taken in
    let u = fresh ctx "req" in
    IR.ELet (u, IR.TUnit, IR.ERequire (b.e_ir, sp), k st1, sp)
  end else if ln = "i" then begin
    match st.ls_loops with
    | v :: _ -> k (push_entries st [ var_ent v FInt sp ])
    | [] ->
        fail_diag "FRTH-E-NAME" "I outside DO in lowering" sp
  end else if ln = "elem" then begin
    match st.ls_folds with
    | [] -> fail_diag "FRTH-E-NAME" "ELEM outside fold in lowering" sp
    | fc :: _ ->
        if fc.fc_mint then begin
          let mint_wire = wire ctx fc.fc_elem_ty in
          let template =
            with_wire (ent (IR.EVar (fc.fc_elem_var, sp)) fc.fc_elem_ty) mint_wire
          in
          emit_op ctx ~mayfail:true
            (IR.EUnop (IR.DecodeData mint_wire, IR.EVar (fc.fc_elem_var, sp), sp))
            template st sp k
        end
        else
          k
            (push_entries st
               [ var_entw fc.fc_elem_var fc.fc_elem_ty
                   (wire ctx fc.fc_elem_ty) sp ])
  end else if ln = "idx" then begin
    match st.ls_folds with
    | [] -> fail_diag "FRTH-E-NAME" "IDX outside fold in lowering" sp
    | fc :: _ -> k (push_entries st [ var_ent fc.fc_idx_var FInt sp ])
  end else if ln = ">r" then begin
    let (st1, taken) = pop_entries ctx st 1 sp ">R" in
    k { st1 with ls_ret = st1.ls_ret @ taken }
  end else if ln = "r>" then begin
    match List.rev st.ls_ret with
    | [] -> fail_diag "FRTH-E-RSTACK" "R> on empty return stack in lowering" sp
    | x :: rest ->
        k
          (push_entries { st with ls_ret = List.rev rest } [ x ])
  end else if ln = "r@" then begin
    match List.rev st.ls_ret with
    | [] -> fail_diag "FRTH-E-RSTACK" "R@ on empty return stack in lowering" sp
    | x :: _ -> k (push_entries st [ x ])
  end else if Ck.is_juggling ln then k (lower_juggling ctx st ln sp)
  else if
    ln = "+" || ln = "-" || ln = "*" || ln = "/" || ln = "mod"
    || ln = "<" || ln = ">" || ln = "<=" || ln = ">=" || ln = "=" || ln = "<>"
    || ln = "and" || ln = "or" || ln = "xor"
  then lower_binop ctx st ln sp k
  else if ln = "*/" then lower_star_slash ctx st sp k
  else if ln = "0=" then begin
    let (st1, taken) = pop_entries ctx st 1 sp "0=" in
    let e = List.hd taken in
    (match e.e_int with
    | Some z ->
        k (push_entries st1 [ ent (IR.EBool (Z.equal z Z.zero, sp)) FBool ])
    | None ->
        let template = ent (IR.EBool (false, sp)) FBool in
        emit_op ctx ~mayfail:false
          (IR.EBinop (IR.Eq, e.e_ir, IR.EInt (Z.zero, sp), sp))
          template st1 sp k)
  end else if ln = "invert" || ln = "not" then begin
    let (st1, taken) = pop_entries ctx st 1 sp what in
    let e = List.hd taken in
    match e.e_ir with
    | IR.EBool (b, _) -> k (push_entries st1 [ ent (IR.EBool (not b, sp)) FBool ])
    | _ ->
        let template = ent (IR.EBool (false, sp)) FBool in
        emit_op ctx ~mayfail:false
          (IR.EUnop (IR.Not, e.e_ir, sp)) template st1 sp k
  end else if ln = "int>lov" || ln = "int>bps" then begin
    (* Runtime range guard on the explicit nominal conversion. *)
    let (st1, taken) = pop_entries ctx st 1 sp what in
    let e = List.hd taken in
    let (out_ty, hi) =
      if ln = "int>lov" then (FLov, Ck.lovelace_max) else (FBps, Ck.bps_max)
    in
    (match e.e_int with
    | Some z ->
        if Z.compare z Z.zero < 0 || Z.compare z hi > 0 then
          fail_diag "FRTH-E-RANGE" (what ^ ": literal out of range") sp;
        k (push_entries st1 [ { e with e_ty = out_ty } ])
    | None ->
        if not ctx.guards_on then
          k (push_entries st1 [ { e with e_ty = out_ty } ])
        else begin
          let u = fresh ctx "rng" in
          let cond =
            IR.EBinop (IR.And,
              IR.EBinop (IR.Gte, e.e_ir, IR.EInt (Z.zero, sp), sp),
              IR.EBinop (IR.Lte, e.e_ir, IR.EInt (hi, sp), sp), sp)
          in
          IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp),
            k (push_entries st1 [ { e with e_ty = out_ty } ]), sp)
        end)
  end else if starts_with ln ">" && String.length ln > 1 then
    lower_projection ctx st ln sp k
  else if starts_with ln "decode-" then begin
    let plen = String.length "decode-" in
    if String.length ln <= plen then
      fail_diag "FRTH-E-NAME" (what ^ " : unknown generated decode word") sp;
    let type_lower = String.sub ln plen (String.length ln - plen) in
    let (st1, taken) = pop_entries ctx st 1 sp what in
    let e = List.hd taken in
    let ty = FNamed type_lower in
    let wt = wire ctx ty in
    let v = fresh ctx "dec" in
    IR.ELet
      ( v,
        wt,
        IR.EUnop (IR.DecodeData wt, e.e_ir, sp),
        guard_on_var ctx ty v sp
          (k (push_entries st1 [ var_entw v ty wt sp ])),
        sp )
  end else if Option.is_some (List.assoc_opt ln (List.map (fun (n, ty, _) -> (n, ty)) ctx.ck.ck_params)) then begin
    let ty =
      List.assoc ln (List.map (fun (n, ty, _) -> (n, ty)) ctx.ck.ck_params)
    in
    k (push_entries st [ var_entw ln ty (wire ctx ty) sp ])
  end else if Option.is_some (List.assoc_opt ln !(ctx.ck.ck_enum_lits)) then begin
    let (type_lower, tag) = List.assoc ln !(ctx.ck.ck_enum_lits) in
    let ty = FNamed type_lower in
    k (push_entries st [ ent (IR.EMakeVariant (wire ctx ty, tag, [], sp)) ty ])
  end else
    match Ck.prim_effect ln with
    | Some (ins, outs) ->
        let (st1, taken) = pop_entries ctx st (List.length ins) sp what in
        let taken =
          List.map2 (fun e ty -> with_ty e ty) taken ins
        in
        lower_prim ctx st1 ln taken outs sp k
    | None -> (
        match Ck.word_info_of ctx.ck ln with
        | None ->
            fail_diag "FRTH-E-NAME"
              (Printf.sprintf "unknown word %s in lowering" w) sp
        | Some wi -> lower_call ctx ~rej_ty st wi sp k)

and lower_juggling _ctx st ln sp =
  let pick n =
    let len = List.length st.ls_data in
    if len < n then
      fail_diag "FRTH-E-UNDERFLOW"
        (String.uppercase_ascii ln ^ " needs " ^ string_of_int n ^ " item(s)") sp;
    let rec take k xs acc =
      if k = 0 then (List.rev acc, xs)
      else
        match xs with
        | [] -> (List.rev acc, [])
        | x :: rest -> take (k - 1) rest (x :: acc)
    in
    let (taken_rev, rest_rev) = take n (List.rev st.ls_data) [] in
    ({ st with ls_data = List.rev rest_rev }, List.rev taken_rev)
  in
  match ln with
  | "dup" ->
      (match List.rev st.ls_data with
      | [] -> fail_diag "FRTH-E-UNDERFLOW" "DUP needs 1 item" sp
      | x :: _ -> push_entries st [ x ])
  | "drop" -> fst (pick 1)
  | "swap" ->
      let (b, t) = pick 2 in
      (match t with [ a; c ] -> push_entries b [ c; a ] | _ -> b)
  | "over" ->
      (match List.rev st.ls_data with
      | _ :: x :: _ -> push_entries st [ x ]
      | _ -> fail_diag "FRTH-E-UNDERFLOW" "OVER needs 2 items" sp)
  | "rot" ->
      let (b, t) = pick 3 in
      (match t with [ a; c; d ] -> push_entries b [ c; d; a ] | _ -> b)
  | "-rot" ->
      let (b, t) = pick 3 in
      (match t with [ a; c; d ] -> push_entries b [ d; a; c ] | _ -> b)
  | "nip" ->
      let (b, t) = pick 2 in
      (match t with [ _; c ] -> push_entries b [ c ] | _ -> b)
  | "tuck" ->
      let (b, t) = pick 2 in
      (match t with [ a; c ] -> push_entries b [ c; a; c ] | _ -> b)
  | "2dup" ->
      let (_, t) = pick 2 in
      push_entries st t
  | "2drop" -> fst (pick 2)
  | "2swap" ->
      let (b, t) = pick 4 in
      (match t with [ a; c; d; e ] -> push_entries b [ d; e; a; c ] | _ -> b)
  | _ -> st







and lower_binop ctx st ln sp k =
  let (st1, taken) = pop_entries ctx st 2 sp (String.uppercase_ascii ln) in
  let (a, b) =
    match taken with [ x; y ] -> (x, y) | _ -> fail_diag "FRTH-E-UNDERFLOW" "binop" sp
  in
  (* Constant folding (<=256 bits; literal div-by-zero refused). *)
  (match (a.e_int, b.e_int) with
  | Some x, Some y when bits_ok x && bits_ok y ->
      let r_int =
        match ln with
        | "+" -> Some (Z.add x y)
        | "-" -> Some (Z.sub x y)
        | "*" -> Some (Z.mul x y)
        | "/" ->
            if Z.equal y Z.zero then
              fail_diag "FRTH-E-DIV0" "literal division by zero" sp;
            Some (Z.div x y)
        | "mod" ->
            if Z.equal y Z.zero then
              fail_diag "FRTH-E-DIV0" "literal modulo by zero" sp;
            Some (Z.rem x y)
        | lt_or_gt ->
            ignore lt_or_gt;
            None
      in
      (match r_int with
      | Some r when bits_ok r ->
          let out_ty = nominal_result a b in
          k (push_entries st1
               [ { (ent (IR.EInt (r, sp)) out_ty) with e_int = Some r } ])
      | Some _ ->
          (* Result exceeds the fold cap: fall through to runtime op. *)
          lower_binop_runtime ctx st1 a b ln sp k
      | None ->
          let r_bool =
            match ln with
            | "<" -> Z.compare x y < 0
            | ">" -> Z.compare x y > 0
            | "<=" -> Z.compare x y <= 0
            | ">=" -> Z.compare x y >= 0
            | "=" -> Z.equal x y
            | "<>" -> not (Z.equal x y)
            | _ -> false
          in
          k (push_entries st1 [ ent (IR.EBool (r_bool, sp)) FBool ]))
  | _ -> lower_binop_runtime ctx st1 a b ln sp k)

and lower_binop_runtime ctx st1 a b ln sp k =
  let (op, out_ty, mayfail, out_wire) =
    match ln with
    | "+" -> (IR.Add, nominal_result a b, false, IR.TInt)
    | "-" -> (IR.Sub, nominal_result a b, false, IR.TInt)
    | "*" -> (IR.Mul, nominal_result a b, false, IR.TInt)
    | "/" -> (IR.Quot, nominal_result a b, true, IR.TInt)
    | "mod" -> (IR.Rem, nominal_result a b, true, IR.TInt)
    | "<" -> (IR.Lt, FBool, false, IR.TBool)
    | ">" -> (IR.Gt, FBool, false, IR.TBool)
    | "<=" -> (IR.Lte, FBool, false, IR.TBool)
    | ">=" -> (IR.Gte, FBool, false, IR.TBool)
    | "=" -> (IR.Eq, FBool, false, IR.TBool)
    | "<>" -> (IR.Neq, FBool, false, IR.TBool)
    | "and" -> (IR.And, FBool, false, IR.TBool)
    | "or" -> (IR.Or, FBool, false, IR.TBool)
    | "xor" -> (IR.Neq, FBool, false, IR.TBool)
    | _ -> (IR.Add, FInt, false, IR.TInt)
  in
  let template = with_wire (ent (IR.EBool (false, sp)) out_ty) out_wire in
  emit_op ctx ~mayfail (IR.EBinop (op, a.e_ir, b.e_ir, sp)) template st1 sp k

and nominal_result a b =
  (* Prefer the non-[FInt] nominal type so [1000 INT>LOV 500 +] stays
     [lov] (literal operands carry [FInt]). *)
  if a.e_ty <> FInt then a.e_ty
  else if b.e_ty <> FInt then b.e_ty
  else a.e_ty

and lower_star_slash ctx st sp k =
  let (st1, taken) = pop_entries ctx st 3 sp "*/" in
  let (a, b, c) =
    match taken with
    | [ x; y; z ] -> (x, y, z)
    | _ -> fail_diag "FRTH-E-UNDERFLOW" "*/" sp
  in
  (match (a.e_int, b.e_int, c.e_int) with
  | Some x, Some y, Some z
    when bits_ok x && bits_ok y && bits_ok z ->
      if Z.equal z Z.zero then
        fail_diag "FRTH-E-DIV0" "literal */ by zero" sp;
      let prod = Z.mul x y in
      if bits_ok prod then begin
        let r = Z.div prod z in
        if bits_ok r then
          k (push_entries st1
               [ { (ent (IR.EInt (r, sp)) a.e_ty) with e_int = Some r } ])
        else lower_star_slash_runtime ctx st1 a b c sp k
      end else lower_star_slash_runtime ctx st1 a b c sp k
  | _ -> lower_star_slash_runtime ctx st1 a b c sp k)

and lower_star_slash_runtime ctx st1 a b c sp k =
  let template = ent (IR.EInt (Z.zero, sp)) a.e_ty in
  emit_op ctx ~mayfail:true
    (IR.EBinop (IR.Quot, IR.EBinop (IR.Mul, a.e_ir, b.e_ir, sp), c.e_ir, sp))
    template st1 sp k

and lower_projection ctx st ln sp k =
  let field_lower = String.sub ln 1 (String.length ln - 1) in
  let (st1, taken) = pop_entries ctx st 1 sp "projection" in
  let e = List.hd taken in
  let rec_lower =
    match e.e_ty with
    | FNamed r -> r
    | _ -> fail_diag "FRTH-E-TYPE" ("projection needs a record, found " ^ Ck.string_of_fty e.e_ty) sp
  in
  (match
     List.find_opt (fun (r, _, _) -> r = rec_lower)
       (Ck.projection_candidates ctx.ck field_lower)
   with
  | None ->
      fail_diag "FRTH-E-TYPE"
        (ln ^ " does not project a field of " ^ rec_lower) sp
  | Some (_, idx, ft) ->
      let template = with_wire (ent (IR.EVar ("", sp)) ft) (wire ctx ft) in
      emit_op ctx ~mayfail:true (IR.EProject (e.e_ir, idx, sp)) template st1 sp k)

and bind_ty_of _ctx e = e.e_wire

and lower_prim ctx st1 ln taken outs sp k =
  let out_ty = match outs with [ t ] -> t | [] -> FUnit | t :: _ -> t in
  let template =
    with_wire (ent (IR.EBool (false, sp)) out_ty) (wire ctx out_ty)
  in
  let ir_of = List.map (fun e -> e.e_ir) taken in
  let emit expr mayfail =
    emit_op ctx ~mayfail expr template st1 sp k
  in
  match ln with
  | "signed-by?" ->
      let who = List.nth taken 0 in
      if ctx.guards_on then begin
        let elem_ir = coerce_expr who IR.TBytes sp in
        emit (IR.EListMem (elem_ir, IR.ETxSignatories sp, sp)) false
      end else begin
        (* Unchecked: the direct fold measures smaller here; the
           EListMem fixpoint expansion only wins under strict checks. *)
        let wv = fresh ctx "signer" in
        let acc = fresh ctx "signacc" and el = fresh ctx "signel" and ix = fresh ctx "signix" in
        let body =
          IR.EBinop (IR.Or, IR.EVar (acc, sp),
            IR.EBinop (IR.Eq, IR.EVar (el, sp), IR.EVar (wv, sp), sp), sp)
        in
        let fold =
          IR.EFold ({ IR.fold_coll = IR.TxSignatories; fold_acc_ty = IR.TBool;
                      fold_acc_init = IR.EBool (false, sp); fold_acc = acc;
                      fold_elem = el; fold_index = ix; fold_pred = None;
                      fold_body = body }, sp)
        in
        IR.ELet (wv, bind_ty_of ctx who, who.e_ir,
          emit_op ctx ~mayfail:false fold template st1 sp k, sp)
      end
  | "paid-to" | "paid-to-script" ->
      let who = List.nth taken 0 in
      let wv = fresh ctx "paywho" in
      let acc = fresh ctx "payacc" and el = fresh ctx "payel" and ix = fresh ctx "payix" in
      let proj =
        if ln = "paid-to" then IR.OutPaysPkh (IR.EVar (wv, sp))
        else IR.OutPaysScript (IR.EVar (wv, sp))
      in
      let body =
        IR.EBinop (IR.Add, IR.EVar (acc, sp),
          IR.EIf (IR.ETxOutProj (proj, IR.EVar (el, sp), sp),
            IR.ETxOutProj (IR.OutLovelace, IR.EVar (el, sp), sp),
            IR.EInt (Z.zero, sp), sp), sp)
      in
      let fold =
        IR.EFold ({ IR.fold_coll = IR.TxOutputs; fold_acc_ty = IR.TInt;
                    fold_acc_init = IR.EInt (Z.zero, sp); fold_acc = acc;
                    fold_elem = el; fold_index = ix; fold_pred = None;
                    fold_body = body }, sp)
      in
      IR.ELet (wv, bind_ty_of ctx who, who.e_ir,
        emit_op ctx ~mayfail:false fold template st1 sp k, sp)
  | "starts-after?" ->
      emit (IR.EFence (IR.StartsAfter, List.hd ir_of, sp)) false
  | "starts-at-or-after?" ->
      emit (IR.EFence (IR.StartsAtOrAfter, List.hd ir_of, sp)) false
  | "ends-before?" ->
      emit (IR.EFence (IR.EndsBefore, List.hd ir_of, sp)) false
  | "ends-at-or-before?" ->
      emit (IR.EFence (IR.EndsAtOrBefore, List.hd ir_of, sp)) false
  | "own-policy" ->
      emit (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp)) true
  | "own-script-hash" -> emit (IR.EOwnScriptHash sp) false
  | "own-tx-out-ref" -> emit (IR.EOwnTxOutRef sp) false
  | "tx-inputs" -> emit (IR.ETxInputs sp) false
  | "tx-ref-inputs" -> emit (IR.ETxRefInputs sp) false
  | "tx-outputs" -> emit (IR.ETxOutputs sp) false
  | "tx-signatories" -> emit (IR.ETxSignatories sp) false
  | "tx-mint" -> emit (IR.ETxMintData sp) false
  | "tx-withdrawals" -> emit (IR.ETxWithdrawals sp) false
  | "tx-certs" -> emit (IR.ETxCerts sp) false
  | "tx-votes" -> emit (IR.ETxVotes sp) false
  | "tx-proposals" -> emit (IR.ETxProposals sp) false
  | "tx-redeemers" -> emit (IR.ETxRedeemers sp) false
  | "tx-datums" -> emit (IR.ETxDatums sp) false
  | "tx-fee" -> emit (IR.ETxFee sp) false
  | "tx-id" -> emit (IR.ETxId sp) false
  | "mint-qty" ->
      emit (IR.EMintQty (List.nth ir_of 0, List.nth ir_of 1, sp)) false
  | "value-qty" ->
      emit (IR.EValueQty (List.nth ir_of 0, List.nth ir_of 1, List.nth ir_of 2, sp)) false
  | "value-lovelace" -> emit (IR.EValueLovelace (List.hd ir_of, sp)) false
  | "constr" ->
      emit (IR.EBinop (IR.ConstrData, List.nth ir_of 0, List.nth ir_of 1, sp)) true
  | "data-kind" -> emit (IR.EDataKind (List.hd ir_of, sp)) false
  | "verify-sig" ->
      emit (IR.ETernop (IR.VerifyEd25519, List.nth ir_of 0, List.nth ir_of 1, List.nth ir_of 2, sp)) false
  | "blake2b-224" -> emit (IR.EUnop (IR.Blake2b_224, List.hd ir_of, sp)) false
  | "blake2b-256" -> emit (IR.EUnop (IR.Blake2b_256, List.hd ir_of, sp)) false
  | "sha2-256" -> emit (IR.EUnop (IR.Sha2_256, List.hd ir_of, sp)) false
  | "sha3-256" -> emit (IR.EUnop (IR.Sha3_256, List.hd ir_of, sp)) false
  | "keccak-256" -> emit (IR.EUnop (IR.Keccak_256, List.hd ir_of, sp)) false
  | "ripemd160" -> emit (IR.EUnop (IR.Ripemd160, List.hd ir_of, sp)) false
  | "out-lovelace" ->
      emit (IR.ETxOutProj (IR.OutLovelace, List.hd ir_of, sp)) true
  | "out-pays-pkh?" ->
      emit (IR.ETxOutProj (IR.OutPaysPkh (List.nth ir_of 0), List.nth ir_of 1, sp)) true
  | "out-pays-script?" ->
      emit (IR.ETxOutProj (IR.OutPaysScript (List.nth ir_of 0), List.nth ir_of 1, sp)) true
  | "out-script-hash" ->
      emit (IR.ETxOutProj (IR.OutScriptHash, List.hd ir_of, sp)) true
  | "out-payment-pkh" ->
      emit (IR.ETxOutProj (IR.OutPaymentPkh, List.hd ir_of, sp)) true
  | "out-asset-qty" ->
      emit
        (IR.ETxOutProj
           (IR.OutAsset
              { policy = List.nth ir_of 0; token = List.nth ir_of 1 },
            List.nth ir_of 2, sp))
        true
  | "out-inline-datum" ->
      emit (IR.ETxOutProj (IR.OutInlineDatum, List.hd ir_of, sp)) true
  | "unconstr-tag" ->
      emit (IR.EUnop (IR.UnConstrTag, List.hd ir_of, sp)) true
  | "unconstr-fields" ->
      emit (IR.EUnop (IR.UnConstrFields, List.hd ir_of, sp)) true
  | "list-nth-data" ->
      let hv = fresh ctx "nthdata" in
      emit
        (IR.EMatchVariant
           ( IR.EListAt (List.nth ir_of 0, List.nth ir_of 1, sp),
             [
               { IR.arm_tag = 0;
                 IR.binders = [ (hv, IR.TOpaqueData) ];
                 IR.arm_body = IR.EVar (hv, sp) };
               { IR.arm_tag = 1;
                 IR.binders = [];
                 IR.arm_body =
                   IR.EReject (IR.TOpaqueData, "forthano: list-nth-data out of range", sp) };
             ],
             sp ))
        true
  | "idata" -> emit (IR.EUnop (IR.IData, List.hd ir_of, sp)) false
  | "bdata" -> emit (IR.EUnop (IR.BData, List.hd ir_of, sp)) false
  | "unidata" -> emit (IR.EUnop (IR.UnIData, List.hd ir_of, sp)) true
  | "unbdata" -> emit (IR.EUnop (IR.UnBData, List.hd ir_of, sp)) true
  | "in-out-ref" ->
      emit (IR.ETxInProj (IR.InOutRef, List.hd ir_of, sp)) true
  | "in-output" ->
      emit (IR.ETxInProj (IR.InOutput, List.hd ir_of, sp)) true
  | "lov>int" | "bps>int" | "posix>int" | "int>posix" | "pkh>bytes"
  | "policy>bytes" | "asset>bytes" | "hash32>bytes" | "script-hash>bytes" ->
      (* Zero-cost nominal relabel. *)
      let e = List.hd taken in
      k (push_entries st1 [ { e with e_ty = out_ty } ])
  | "bytes>pkh" ->
      (* FAM-2: runtime 28-byte length guard on the nominal conversion. *)
      let e = List.hd taken in
      (match e.e_hex with
      | Some b when Bytes.length b = 28 ->
          k (push_entries st1 [ { e with e_ty = out_ty } ])
      | _ ->
          if not ctx.guards_on then
            k (push_entries st1 [ { e with e_ty = out_ty } ])
          else begin
            let u = fresh ctx "pkhlen" in
            let cond =
              IR.EBinop
                ( IR.Eq,
                  IR.EUnop (IR.ByteLength, e.e_ir, sp),
                  IR.EInt (Z.of_int 28, sp),
                  sp )
            in
            IR.ELet
              ( u,
                IR.TUnit,
                IR.ERequire (cond, sp),
                k (push_entries st1 [ { e with e_ty = out_ty } ]),
                sp )
          end)
  | _ ->
      fail_diag "FRTH-E-NAME" (Printf.sprintf "unsupported primitive %s" ln) sp

and lower_call ctx ~rej_ty st wi sp k =
  let (st1, taken) = pop_entries ctx st (List.length wi.Ck.wi_in) sp wi.Ck.wi_lower in
  let taken = List.map2 (fun e ty -> with_ty e ty) taken wi.Ck.wi_in in
  let st_in = push_entries st1 taken in
  if List.mem wi.Ck.wi_lower !(ctx.shared) then begin
    let packed_ty = pack_ty ctx wi.Ck.wi_out in
    let call_args =
      List.map2 (fun e ty -> coerce_expr e (scalar_wire ctx ty) sp) taken wi.Ck.wi_in
    in
    let call = IR.ECall (fn_name_of wi.Ck.wi_lower, call_args, sp) in
    match wi.Ck.wi_out with
    | [] ->
        let u = fresh ctx "callu" in
        IR.ELet (u, IR.TUnit, call, k st1, sp)
    | [ t ] ->
        let template =
          with_wire (ent (IR.EVar ("", sp)) t) (scalar_wire ctx t)
        in
        emit_op ctx ~mayfail:true call template st1 sp k
    | _ ->
        let v = fresh ctx "call" in
        IR.ELet
          ( v,
            packed_ty,
            call,
            bind_unpacked ctx v wi.Ck.wi_out sp (fun outs ->
                k (push_entries st1 outs)),
            sp )
  end else begin
    match wi.Ck.wi_def with
    | None ->
        fail_diag "FRTH-E-NAME" "generated word has no body to inline" sp
    | Some wd ->
        step ctx sp;
        lower_seq ctx ~rej_ty st_in wd.wd_body k
  end

(* ---------- deep ingress guards ---------- *)

(* ---------- program assembly ---------- *)

let purpose_ir = function
  | Spending -> SC.Spending
  | Minting -> SC.Minting
  | Certifying -> SC.Certifying
  | Rewarding -> SC.Rewarding
  | Voting -> SC.Voting
  | Proposing -> SC.Proposing

let build_shared_fns ctx =
  List.iter
    (fun ln ->
      match Ck.word_info_of ctx.ck ln with
      | None -> ()
      | Some wi -> (
          match wi.Ck.wi_def with
          | None -> ()
          | Some wd ->
              let param_vars =
                List.map (fun _ -> fresh ctx "arg") wi.Ck.wi_in
              in
              let ir_params =
                List.map2 (fun v t -> (v, scalar_wire ctx t)) param_vars wi.Ck.wi_in
              in
              let packed_ty = pack_ty ctx wi.Ck.wi_out in
              let init =
                { ls_data =
                    List.map2
                      (fun v t -> var_entw v t (scalar_wire ctx t) wd.wd_span)
                      param_vars wi.Ck.wi_in;
                  ls_ret = []; ls_loops = []; ls_folds = [] }
              in
              let body =
                lower_seq ctx ~rej_ty:packed_ty init wd.wd_body (fun out_st ->
                    pack_expr ctx packed_ty out_st.ls_data wd.wd_span)
              in
              let decl =
                { IR.fn_name = fn_name_of ln; fn_params = ir_params;
                  fn_return = packed_ty; fn_body = body; fn_span = wd.wd_span }
              in
              Hashtbl.replace ctx.built_fns ln decl;
              ctx.fn_order := ln :: !(ctx.fn_order)))
    !(ctx.shared)

let count_expr_nodes e =
  let cap = max_ir_nodes + 1 in
  let add a b = if a + b > cap then cap else a + b in
  let rec go e =
    match e with
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
    | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
    | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _
    | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _ | IR.ETxDatumLookup _
    | IR.ETxRedeemerLookup _ | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _
    | IR.ETxMintData _ | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
    | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
    | IR.ETxDatums _ | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _
    | IR.EReject _ ->
        1
    | IR.ELet (_, _, a, b, _) -> add 1 (add (go a) (go b))
    | IR.ECall (_, args, _) -> List.fold_left (fun a x -> add a (go x)) 1 args
    | IR.EUnop (_, a, _) -> add 1 (go a)
    | IR.EBinop (_, a, b, _) -> add 1 (add (go a) (go b))
    | IR.ETernop (_, a, b, c, _) -> add 1 (add (go a) (add (go b) (go c)))
    | IR.EIf (a, b, c, _) -> add 1 (add (go a) (add (go b) (go c)))
    | IR.EDispatch (arms, _) ->
        List.fold_left (fun a arm -> add a (go arm.IR.dispatch_body)) 1 arms
    | IR.EMakeRecord (_, xs, _) ->
        List.fold_left (fun n x -> add n (go x)) 1 xs
    | IR.EMakeVariant (_, _, xs, _) ->
        List.fold_left (fun n x -> add n (go x)) 1 xs
    | IR.EListCons (a, b, _) -> add 1 (add (go a) (go b))
    | IR.EProject (a, _, _) -> add 1 (go a)
    | IR.EMatchVariant (a, arms, _) ->
        List.fold_left (fun n arm -> add n (go arm.IR.arm_body)) (add 1 (go a)) arms
    | IR.ETxInProj (proj, a, _) ->
        let payloads =
          match proj with
          | IR.InTxOut p -> IR.txout_payloads p
          | _ -> []
        in
        List.fold_left (fun n x -> add n (go x)) (add 1 (go a)) payloads
    | IR.ETxOutProj (proj, a, _) ->
        List.fold_left (fun n x -> add n (go x)) (add 1 (go a)) (IR.txout_payloads proj)
    | IR.EListRev (a, _) | IR.EMapKeys (a, _) | IR.EMapEntries (a, _)
    | IR.EValueLovelace (a, _) | IR.EListLen (a, _) | IR.EDataKind (a, _)
    | IR.ERequire (a, _) | IR.EWithdrawOf (a, _) ->
        add 1 (go a)
    | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) | IR.EMapLookup (a, b, _)
    | IR.EMintQty (a, b, _) ->
        add 1 (add (go a) (go b))
    | IR.EValueQty (a, b, c, _) -> add 1 (add (go a) (add (go b) (go c)))
    | IR.EFold (spec, _) ->
        add 1
          (add (go spec.IR.fold_acc_init)
             (add (go spec.IR.fold_body)
                (match spec.IR.fold_pred with Some p -> go p | None -> 0)))
    | IR.EFindUnique (spec, _) ->
        add 1 (add (go spec.IR.find_pred) (go spec.IR.find_body))
    | IR.EForRange (spec, _) ->
        add 1
          (add (go spec.IR.for_lo)
             (add (go spec.IR.for_hi)
                (add (go spec.IR.for_acc_init)
                   (add (go spec.IR.for_body)
                      (match spec.IR.for_stop with Some s -> go s | None -> 0)))))
    | IR.EMapFold (spec, _) ->
        add 1 (add (go spec.IR.map_fold_map)
               (add (go spec.IR.map_fold_acc_init) (go spec.IR.map_fold_body)))
    | IR.EMatchList (spec, _) ->
        add 1 (add (go spec.IR.ml_list) (add (go spec.IR.ml_nil) (go spec.IR.ml_cons)))
    | IR.EFence (_, a, _) -> add 1 (go a)
    | IR.EFoldTree (spec, _) ->
        List.fold_left (fun n arm -> add n (go arm.IR.ta_body)) 1 spec.IR.ft_arms
    | _ -> 1
  in
  go e


let build_program ?(guards_on = true) (ck : Ck.t) =
  let ctx =
    { ck; counter = ref 0; steps = ref 0; shared = ref (compute_shared ck);
      built_fns = Hashtbl.create 16; fn_order = ref [];
      guard_memo = Hashtbl.create 32; guards_on }
  in
  try
    build_shared_fns ctx;
    let (purpose, entry_name, esp) =
      match ck.ck_prog.prog_entry with
      | Some (p, wn, sp) -> (p, lower wn, sp)
      | None ->
          fail_diag "FRTH-E-PURPOSE" "no ENTRY in lowering" ck.ck_prog.prog_span
    in
    let wi =
      match Ck.word_info_of ck entry_name with
      | Some wi -> wi
      | None -> fail_diag "FRTH-E-NAME" "entry word missing in lowering" esp
    in
    let wd =
      match wi.Ck.wi_def with
      | Some wd -> wd
      | None -> fail_diag "FRTH-E-NAME" "entry word has no body" esp
    in
    let sp0 = wd.wd_span in
    let (datum_ty, redeemer_ty) =
      match purpose with
      | Spending -> (
          match wi.Ck.wi_in with
          | [ d; r ] -> (Some d, r)
          | _ -> fail_diag "FRTH-E-EFFECT" "spending entry shape" esp)
      | _ -> (
          match wi.Ck.wi_in with
          | [ r ] -> (None, r)
          | _ -> fail_diag "FRTH-E-EFFECT" "entry shape" esp)
    in
    let datum_var = "frth_datum" and red_var = "frth_redeemer" in
    let init_data =
      (match datum_ty with
      | Some d -> [ var_entw datum_var d (wire ctx d) sp0 ]
      | None -> [])
      @ [ var_entw red_var redeemer_ty (wire ctx redeemer_ty) sp0 ]
    in
    let init = { ls_data = init_data; ls_ret = []; ls_loops = []; ls_folds = [] } in
    let core =
      lower_seq ctx ~rej_ty:IR.TUnit init wd.wd_body (fun out_st ->
          match out_st.ls_data with
          | [ b ] -> IR.ERequire (b.e_ir, sp0)
          | _ ->
              fail_diag "FRTH-E-EFFECT"
                "entry must leave exactly one bool" sp0)
    in
    let core =
      List.fold_left
        (fun rest (pn, pty, _) ->
          guard_on_expr ctx pty (IR.EVar (pn, sp0)) sp0 rest)
        core ck.ck_params
    in
    let core =
      match datum_ty with
      | Some d -> guard_on_var ctx d datum_var sp0 core
      | None -> core
    in
    let core = guard_on_var ctx redeemer_ty red_var sp0 core in
    let body =
      (match datum_ty with
      | Some d ->
          IR.ELet (datum_var, wire ctx d, IR.EDatum (wire ctx d, sp0),
            IR.ELet (red_var, wire ctx redeemer_ty,
              IR.ERedeemer (wire ctx redeemer_ty, sp0), core, sp0), sp0)
      | None ->
          IR.ELet (red_var, wire ctx redeemer_ty,
            IR.ERedeemer (wire ctx redeemer_ty, sp0), core, sp0))
    in
    let fns =
      List.rev_map
        (fun ln -> Hashtbl.find ctx.built_fns ln) !(ctx.fn_order)
    in
    let prog =
      { IR.prog_name = "forthano_" ^ mangle_id entry_name; language_id = Some "forthano";
        purpose = Some (purpose_ir purpose);
        script_params = List.map (fun (n, ty, _) -> (n, wire ctx ty)) ck.ck_params;
        check_policy = (if guards_on then IR.Strict_lengths else IR.Lenient_lengths);
        source_path = ck.ck_prog.prog_span.filename; fns; body }
    in
    let validate_diags =
      match IR.validate prog with Ok () -> [] | Error ds -> ds
    in
    if validate_diags <> [] then Error validate_diags
    else begin
      let nodes =
        List.fold_left (fun acc f -> acc + count_expr_nodes f.IR.fn_body) 0 fns
        + count_expr_nodes body
      in
      if nodes > max_ir_nodes then
        Error
          [ D.error ~code:"FRTH-E-SIZE"
              ~message:"lowered IR node budget exceeded (100000)"
              ~primary:sp0 ~origin:D.Lowering ~language_id:"forthano" () ]
      else Ok prog
    end
  with Fail ds -> Error ds

let program_of_source ~path source =
  let (ds, ck_opt) = Ck.check_source ~path source in
  match ck_opt with
  | None -> Error ds
  | Some _ when D.has_error ds -> Error ds
  | Some ck -> build_program ck

let param_shape_of_wire = function
  | IR.THash28 ->
      (Cabol_backend.Apply_params.Bytes_data (Some 28), "is declared pkh (28 bytes)")
  | IR.THash32 ->
      (Cabol_backend.Apply_params.Bytes_data (Some 32), "is declared hash32 (32 bytes)")
  | IR.TInt | IR.TPosixTime ->
      (Cabol_backend.Apply_params.Integer_data, "is declared int")
  | IR.TBytes | IR.TAssetName ->
      (Cabol_backend.Apply_params.Bytes_data None, "is declared bytes")
  | _ -> (Cabol_backend.Apply_params.Any_data, "")

let bind_sidecar ?param_tys prog ~sidecar:(path, text) =
  let module AP = Cabol_backend.Apply_params in
  let declared = List.map fst prog.IR.script_params in
  match AP.parse_and_bind ~declared ~path ~text with
  | Error ds -> Error ds
  | Ok bound ->
      let label_of n ty =
        let fallback = snd (param_shape_of_wire ty) in
        match (ty, param_tys) with
        | IR.THash28, Some tys -> (
            match List.assoc_opt n tys with
            | Some FPkh -> "is declared pkh (28 bytes)"
            | Some FPolicy -> "is declared policy (28 bytes)"
            | Some FScriptHash -> "is declared script-hash (28 bytes)"
            | _ -> fallback)
        | _ -> fallback
      in
      let expect =
        List.map
          (fun (n, ty) ->
            let shape, _ = param_shape_of_wire ty in
            let label = label_of n ty in
            { AP.pe_name = n; pe_shape = shape; pe_label = label })
          prog.IR.script_params
      in
      (match AP.check_types ~sidecar:(path, text) ~expect bound with
      | _ :: _ as ds -> Error ds
      | [] ->
          Ok
            (List.filter_map
               (fun (p : Cabol_backend.Backend_config.script_param) ->
                 Option.map
                   (fun d -> (p.Cabol_backend.Backend_config.sp_name, d))
                   p.Cabol_backend.Backend_config.sp_data)
               bound))

let compile_source ?optimization ?debug_labels ?params_sidecar ?emit_source_map
    ?cabol_checks ~path source =
  let ck_prog_span_placeholder =
    { Cabol_backend.Diagnostic.filename = path; line_start = 1; line_end = 1;
      col_start = 0; col_end = 0 }
  in
  let opt_error o =
    Error
      [ D.error ~code:"FRTH-E-OPT"
          ~message:(Printf.sprintf "invalid optimization level %s (expected -O0..-O3)" o)
          ~primary:ck_prog_span_placeholder ~origin:D.Lowering
          ~language_id:"forthano" () ]
  in
  let valid_opt o =
    o = "-O0" || o = "-O1" || o = "-O2" || o = "-O3" || o = "--no-optimize"
    || o = "-O 0" || o = "-O 1" || o = "-O 2" || o = "-O 3"
  in
  let (ds, ck_opt) = Ck.check_source ~path source in
  match ck_opt with
  | None -> Error ds
  | Some _ when D.has_error ds -> Error ds
  | Some ck -> (
      match optimization with
      | Some o when not (valid_opt o) -> opt_error o
      | _ -> (
      let guards_on =
        Option.fold ~none:true
          ~some:(fun cp -> cp.Cabol_common.Check_policy.fault_guards)
          cabol_checks
      in
      match build_program ~guards_on ck with
      | Error ds2 -> Error (ds @ ds2)
      | Ok prog -> (
          let params =
            match params_sidecar with
            | None -> Ok None
            | Some sc -> (
                let tys =
                  List.map (fun (n, ty, _) -> (n, ty)) ck.ck_params
                in
                match bind_sidecar ~param_tys:tys prog ~sidecar:sc with
                | Ok p -> Ok (Some p)
                | Error ds3 -> Error ds3)
          in
          match params with
          | Error ds3 -> Error (ds @ ds3)
          | Ok params ->
              let requested =
                match optimization with
                | None -> Ok None
                | Some o -> (
                    let tokens =
                      List.filter (fun s -> s <> "") (String.split_on_char ' ' o)
                    in
                    match
                      Cabol_backend.Backend_config.extract_optimization_flags
                        ~value_options:[] tokens
                    with
                    | Ok (lvl, []) -> Ok lvl
                    | Ok (_, leftover) ->
                        Error
                          [ D.error ~code:"FRTH-E-OPT"
                              ~message:
                                (Printf.sprintf
                                   "unrecognized optimization arguments: %s"
                                   (String.concat " " leftover))
                              ~primary:ck_prog_span_placeholder
                              ~origin:D.Lowering ~language_id:"forthano" () ]
                    | Error (_code, msg) ->
                        Error
                          [ D.error ~code:"FRTH-E-OPT"
                              ~message:
                                (Printf.sprintf
                                   "invalid optimization flag %s: %s" o msg)
                              ~primary:ck_prog_span_placeholder
                              ~origin:D.Lowering ~language_id:"forthano" () ])
              in
              (match requested with
              | Error ds5 -> Error (ds @ ds5)
              | Ok requested -> (
              let config =
                { (Cabol_backend.Backend_config.default ()) with
                  Cabol_backend.Backend_config.language_id = "forthano";
                  Cabol_backend.Backend_config.emit_source_map =
                    (match emit_source_map with Some b -> b | None -> false) }
              in
              let cabol_checks =
                Option.map
                  (Cabol_common.Check_policy.with_d2_for_level
                     (Option.value requested
                        ~default:config.Cabol_backend.Backend_config.optimization))
                  cabol_checks
              in
              (match
                 Cabol_backend.Cardano_ir_lower.compile ?requested_optimization:requested
                   ?debug_labels ?params ?cabol_checks config prog
               with
              | Ok outcome ->
                  Ok
                    { outcome with
                      Cabol_backend.Compile.diagnostics =
                        ds @ outcome.Cabol_backend.Compile.diagnostics }
              | Error ds4 -> Error (ds @ ds4)))))))
