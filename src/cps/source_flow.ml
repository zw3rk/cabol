(** Flow-sensitive CBL-84/BE-CPS-WF validation over a desugared
    program. See the .mli. Binder/introduction sites are collected
    in a pre-pass (with write-span locations, mirroring
    [Source_refs]); the main pass then walks the entry paragraph's
    flow — branches merge, loops reach a fixpoint, PERFORM calls
    carry the caller's environment in and only implicit-write
    bindings back out (loop/map/MATCH binders are paragraph-local),
    while a varying counter persists in its own paragraph after the
    loop. A reference whose spelling differs in case from every
    reaching binding is refused CBL-84 against the reaching (or,
    failing that, the latest global) introduction; an exact-spelling
    read no binding reaches is refused BE-CPS-WF when the read is
    live (its destination is used, it has no destination, or it sits
    in a performed paragraph). *)

open Cabol_common.Ast
module Error = Transform_error

let up s = String.uppercase_ascii s
let same a b = String.equal (up a) (up b)

type kind = Implicit | Varying_b | Map_b | Match_b
type binding = { b_spell : string; b_loc : loc; b_kind : kind }
(* Flow environment: uppercase name -> reaching bindings. *)
type fenv = (string * binding list) list

type ctx = {
  prog : program;
  decl_upper : string list;
  skip_upper : string list;
  intros : (string * loc) list;
  used_exact : string list;
  para_map : (string * paragraph node) list;
  mutable flow_mode : bool;
  mutable performed_now : bool;
  mutable hidden_items : binding list;
  executed : (string * loc) list ref;
  reached : string list ref;
  on_stack : string list ref;
  cache : (string * fenv) list ref;
  (* Report the most recent candidate. Keep the first reference on ties. *)
  mutable deferred : ((string * int * int) * (unit -> unit)) option;
}

let refuse84 at_loc ref_spell cand_spell cand_loc =
  Source_cbl77.refuse_case_mismatch at_loc ref_spell cand_spell
    (Source_cbl77.cbl84_decl_at at_loc.filename cand_loc)

let refuse_be at_loc name =
  Error.raise
    (Error.StringRule
       ( at_loc,
         "BE-CPS-WF",
         Printf.sprintf
           "%s is read where no declaration or loop counter reaches it"
           name ))

let loc_key (l : loc) = (l.filename, l.line_start, l.col_start)

let record_deferred ctx cand_loc report =
  let key = loc_key cand_loc in
  match ctx.deferred with
  | Some (old, _) when old >= key -> ()
  | _ -> ctx.deferred <- Some (key, report)

let record84 ctx at_loc ref_spell cand_spell cand_loc =
  record_deferred ctx cand_loc (fun () -> refuse84 at_loc ref_spell cand_spell cand_loc)

let record_be ctx at_loc name =
  record_deferred ctx at_loc (fun () -> refuse_be at_loc name)

let raise_deferred ctx = Option.iter (fun (_, report) -> report ()) ctx.deferred

(* ---------- locations (mirrors Source_refs) ---------- *)

let op_loc prog fallback op =
  let spans = prog.read_operand_spans in
  match List.find_opt (fun (stored, _) -> stored == op) spans with
  | Some (_, l) -> l
  | None -> (
      match op with
      | OpIdentifier s -> (
          match
            List.find_opt
              (fun (stored, _) ->
                match stored with OpIdentifier t -> t == s | _ -> false)
              spans
          with
          | Some (_, l) -> l
          | None -> fallback)
      | _ -> fallback)

let id_loc prog fallback name =
  let spans = prog.read_operand_spans in
  match
    List.find_opt
      (fun (stored, _) ->
        match stored with OpIdentifier t -> t == name | _ -> false)
      spans
  with
  | Some (_, l) -> l
  | None -> (
      match Transform_utils.occ_loc_of prog.occ_identities name with
      | Some l -> l
      | None -> fallback)

let write_loc prog stmt i =
  match List.find_opt (fun (n, _) -> n == stmt) prog.write_span_stmts with
  | Some (_, locs) -> (
      match List.nth_opt locs i with Some l -> l | None -> stmt.loc)
  | None -> stmt.loc

let occ_binder_loc prog stmt name =
  let cands =
    List.filter_map
      (fun (n, _, l) -> if String.equal n name then Some l else None)
      prog.occ_identities
  in
  match cands with
  | [] -> stmt.loc
  | _ ->
      let dist l =
        (abs (l.line_start - stmt.loc.line_start), abs (l.col_start - stmt.loc.col_start))
      in
      List.fold_left
        (fun best l -> if dist l < dist best then l else best)
        (List.hd cands) cands

(* ---------- environment ---------- *)

let lookup env u = match List.assoc_opt u env with Some l -> l | None -> []

let mem_binding b l =
  List.exists
    (fun x ->
      String.equal x.b_spell b.b_spell && x.b_loc = b.b_loc && x.b_kind = b.b_kind)
    l

let add_binding env b =
  let u = up b.b_spell in
  let cur = lookup env u in
  if mem_binding b cur then env
  else (u, cur @ [ b ]) :: List.remove_assoc u env

let shadow_binding env b =
  let u = up b.b_spell in
  (u, [ b ]) :: List.remove_assoc u env

let merge_env a b =
  List.fold_left
    (fun acc (u, bs) ->
      let cur = lookup acc u in
      let merged =
        List.fold_left
          (fun m x -> if mem_binding x m then m else m @ [ x ])
          cur bs
      in
      (u, merged) :: List.remove_assoc u acc)
    a b

let remove_upper env u = List.remove_assoc u env

(* Bindings are appended in flow order. A call can execute a later
   source line before the next statement in its caller. *)
let latest_binding bs = List.hd (List.rev bs)

let env_key env =
  let parts =
    List.concat_map
      (fun (u, bs) ->
        List.map
          (fun b ->
            Printf.sprintf "%s=%s@%d:%d:%s" u b.b_spell b.b_loc.line_start
              b.b_loc.col_start
              (match b.b_kind with
              | Implicit -> "i"
              | Varying_b -> "v"
              | Map_b -> "m"
              | Match_b -> "t"))
          bs)
      env
  in
  String.concat ";" (List.sort String.compare parts)

(* A numeric PERFORM VARYING initializes its counter even on zero
   trips. Its final value travels across the paragraph boundary.
   MAP entries and MATCHING binders are scoped to the body. *)
let exported b = b.b_kind = Implicit || b.b_kind = Varying_b

(** An exact rewrite can change the reaching source location even
    when the spelling is unchanged. Carry that location to the caller. *)
let implicit_delta caller_env exit_env =
  List.filter_map
    (fun (u, bs) ->
      let fresh =
        List.filter
          (fun b ->
            exported b
            && not (mem_binding b (lookup caller_env u)))
          bs
      in
      match fresh with [] -> None | _ -> Some (u, fresh))
    exit_env

let implicit_only env =
  List.filter_map
    (fun (u, bs) ->
      match List.filter exported bs with
      | [] -> None
      | l -> Some (u, l))
    env

(* ---------- name classification ---------- *)

let is_skip ctx name =
  name = "" || up name = "TRUE" || up name = "FALSE" || up name = "OMITTED"
  || List.mem (up name) ctx.decl_upper
  || List.mem (up name) ctx.skip_upper

let note_executed ctx name l =
  if not (is_skip ctx name) then
    let cur = !(ctx.executed) in
    if not (List.exists (fun (n, l2) -> n = name && l2 = l) cur) then
      ctx.executed := cur @ [ (name, l) ]

let global_candidates ctx name =
  List.filter (fun (s, _) -> same s name) ctx.intros

let last_candidate ctx name =
  let cs = global_candidates ctx name in
  match cs with
  | [] -> None
  | _ -> Some (List.nth cs (List.length cs - 1))

let eligible ctx name dests =
  ctx.flow_mode
  && (ctx.performed_now
      || dests = []
      || List.mem name dests
      || List.exists (fun d -> List.mem d ctx.used_exact) dests)

(* ---------- reference checks ---------- *)

let check_read ctx env at_loc name dests =
  if is_skip ctx name then env
  else
    let bs = lookup env (up name) in
    if bs <> [] then
      if List.exists (fun b -> b.b_spell = name) bs then env
      else
        let b = latest_binding bs in
        record84 ctx at_loc name b.b_spell b.b_loc;
        env
    else
      match last_candidate ctx name with
      | Some (s, l) when s <> name ->
          record84 ctx at_loc name s l;
          env
      | Some _ ->
          if eligible ctx name dests then (
            record_be ctx at_loc name;
            env)
          else env
      | None -> env

let check_write ctx env at_loc name =
  if is_skip ctx name then env
  else
    let bs = lookup env (up name) in
    if bs <> [] then
      if List.exists (fun b -> b.b_spell = name) bs then
        (* An exact implicit rewrite re-registers the declared-at
           location (latest write wins); binder bindings keep theirs. *)
        if
          List.exists
            (fun b -> b.b_spell = name && b.b_kind = Implicit)
            bs
        then
          shadow_binding env
            { b_spell = name; b_loc = at_loc; b_kind = Implicit }
        else env
      else
        let b = latest_binding bs in
        record84 ctx at_loc name b.b_spell b.b_loc;
        (* A performed paragraph can supply the reaching definition
           on its next invocation. Keep that write in its exit state. *)
        if ctx.performed_now && b.b_kind = Implicit then
          shadow_binding env { b_spell = name; b_loc = at_loc; b_kind = Implicit }
        else env
    else (
      (* A later introduction in a different branch cannot shadow a
         write that has not executed yet. *)
      (match List.find_opt (fun (s, _) -> same s name && s <> name)
               (List.rev !(ctx.executed)) with
      | Some (s, l) -> record84 ctx at_loc name s l
      | None -> ());
      note_executed ctx name at_loc;
      add_binding env { b_spell = name; b_loc = at_loc; b_kind = Implicit })

(* ---------- introduction pre-passes ---------- *)

let select_name = function
  | SelectScript (n, _) | SelectKeyHash (n, _) | SelectData (n, _)
  | SelectUtxo (n, _) | SelectReferenceInput (n, _, _) | SelectBytes (n, _, _)
  | SelectAddress (n, _, _) ->
      n

let indexed_names entries =
  let rec walk acc entries =
    List.fold_left
      (fun acc (e : data_entry node) ->
        match e.node with
        | DataDescription d ->
            let acc =
              match d.occurs with
              | Some (_, Some idx) -> idx :: acc
              | _ -> acc
            in
            walk acc d.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  walk [] entries

let skip_uppers prog decls =
  let selects =
    List.map select_name
      (prog.environment.node.reference_inputs
      @ prog.environment.node.reference_scripts)
  in
  let params = List.map fst prog.script_parameters in
  let proc = prog.procedure.node in
  let using =
    (match proc.procedure_using with Some n -> [ n ] | None -> [])
    @ List.concat_map (fun (ep : entry_point node) -> ep.node.entry_using)
        proc.entry_points
  in
  let indexed =
    indexed_names prog.data.node.working_storage
    @ List.concat_map (fun (_, _, e) -> indexed_names e)
        prog.data.node.linkage_records
  in
  List.map up (selects @ params @ using @ indexed)
  @ List.map (fun (d : Transform_context.cbl77_decl) -> up d.c77_spelling) decls

(** Bare name an operand write denotes, if any. *)
let operand_name = function
  | OpIdentifier id | OpArrayAccess (id, _) -> Some id
  | _ -> None

let collect_intros_and_used prog is_skip_name =
  let intros = ref [] in
  let used = ref [] in
  let intro name l =
    if not (is_skip_name name) then intros := !intros @ [ (name, l) ]
  in
  let intro_op l op =
    match operand_name op with Some n -> intro n l | None -> ()
  in
  let use name = if name <> "" then used := name :: !used in
  let rec use_operand = function
    | OpIdentifier id -> use id
    | OpArrayAccess (_, idxs) -> List.iter use_operand idxs
    | OpQualifiedArray (_, _, idxs) -> List.iter use_operand idxs
    | OpFunctionCall (_, args) -> List.iter use_operand args
    | OpQualified _ | OpQualifiedMulti _ | OpLiteral _ | OpInteger _
    | OpBool _ | OpDecimal _ ->
        ()
  and use_arith = function
    | AEOperand op -> use_operand op
    | AEBinary (l, _, r) -> use_arith l.node; use_arith r.node
    | AELengthOf id -> use id
  and use_cond = function
    | CondCompare (l, _, r) -> use_arith l.node; use_arith r.node
    | CondIdentifier _ | CondQualified _ -> ()
    | CondContains (a, b) -> use a; use b
    | CondContainsOp (a, o) -> use a; use_operand o
    | CondIn (o, a) -> use_operand o; use a
    | CondNot c -> use_cond c.node
    | CondAnd (a, b) | CondOr (a, b) -> use_cond a.node; use_cond b.node
    | CondTrue | CondFalse -> ()
  and use_voc (vc : value_or_condition node) =
    match vc.node with
    | ValueCond o -> use_operand o
    | Condition c -> use_cond c.node
    | RangeCond (a, b) -> use_operand a; use_operand b
  and stmts ss = List.iter stmt ss
  and stmt st =
    let wl i = write_loc prog st i in
    match st.node with
    | IfStmt { condition; then_stmts; else_stmts } ->
        use_cond condition.node;
        stmts then_stmts;
        Option.iter stmts else_stmts
    | EvaluateStmt { expr; when_clauses; when_other } ->
        use expr;
        List.iter
          (fun (vc, body) -> use_voc vc; stmts body)
          when_clauses;
        Option.iter stmts when_other
    | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
        use scrutinee;
        List.iter
          (fun arm ->
            List.iter (fun b -> intro b st.loc) arm.arm_binds;
            stmts arm.arm_stmts)
          arms;
        Option.iter stmts when_other
    | PerformStmt p -> perform st p
    | MoveStmt (src, dest) ->
        use_operand src.node;
        intro_op (wl 0) dest
    | MoveDisclosureStmt (src, _) -> use_operand src.node
    | MoveCorresponding (g1, g2, _) -> use g1; use g2; intro g2 (wl 0)
    | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
    | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
        use_operand source.node;
        intro_op (wl 0) dest;
        Option.iter stmts on_size_error;
        Option.iter stmts not_on_size_error
    | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
        use_arith expr.node;
        intro dest (wl 0);
        List.iteri (fun i d -> intro d (wl (i + 1))) extra_dests;
        Option.iter stmts on_size_error;
        Option.iter stmts not_on_size_error
    | InspectStmt { target; tallying; for_what } ->
        use target;
        intro tallying (wl 1);
        (match for_what with
        | InspectIdentifier id | InspectAnyAsset id | InspectAll id -> use id)
    | InspectReplacingStmt { target; search; replacement; _ } ->
        use_operand search;
        use_operand replacement;
        intro target (wl 0)
    | ValidateStmt v -> (
        match v with
        | ValidateSignature id -> use id
        | ValidateSignatureThreshold t ->
            List.iter use t.threshold_signers;
            Option.iter (List.iter use) t.threshold_present_flags;
            use_operand t.threshold_at_least
        | ValidateTimeAfter id | ValidateTimeBefore id | ValidateRangeEndAfter id ->
            use id)
    | AssertStmt a -> assert_use a
    | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt
    | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
        ()
    | DisplayStmt op -> use_operand op
    | StringStmt s ->
        List.iter
          (fun (src, delim) ->
            use_operand src;
            match delim with
            | Some (DelimitedBy d) -> use_operand d
            | Some DelimitedSize | None -> ())
          s.sources;
        intro s.target (wl 0);
        Option.iter (fun p -> intro p (wl 1)) s.string_pointer
    | UnstringStmt u ->
        use_operand u.source;
        List.iter (fun d -> use_operand d) u.delimiters;
        List.iteri (fun i t -> intro t (wl i)) u.targets;
        let n = List.length u.targets in
        Option.iter (fun p -> intro p (wl n)) u.unstring_pointer;
        let n2 = if u.unstring_pointer = None then n else n + 1 in
        Option.iter (fun t -> intro t (wl n2)) u.tallying
    | SetStmt (SetIndex (id, value)) ->
        use_operand value;
        intro id (wl 0)
    | SetStmt (SetCondition _) -> ()
    | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses }) ->
        use table_name;
        (match varying with
        | Some v -> intro v (wl 0)
        | None -> ());
        List.iter
          (fun (w, body) -> use_cond w.node; stmts body)
          when_clauses;
        stmts at_end
    | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
        use table_name;
        let w, body = when_clause in
        use_cond w.node;
        stmts body;
        stmts at_end
    | CallStmt c ->
        List.iter use_operand c.using_params;
        Option.iter (fun r -> intro r (wl 0)) c.returning
    | GobackStmt ret -> Option.iter use_operand ret
  and assert_use = function
    | AssertWithReason (a, _) -> assert_use a
    | AssertOutputHasValue (_, id) | AssertOutputAtScriptHash (_, id)
    | AssertOutputHasDatum (_, id) | AssertOutputMatches (_, id)
    | AssertMintedValue id | AssertTxInputAtScriptHash id ->
        use id
    | AssertOutputDatumConstr (_, _, ops) -> List.iter use_operand ops
    | AssertOutputDatumFrom (_, datum_id, replacements) ->
        use datum_id;
        List.iter
          (fun r -> use_operand r.replace_value)
          replacements
    | AssertContinuingOutput (_, script_hash, clauses) ->
        use script_hash;
        List.iter
          (function
            | ContinuingCount o -> use_operand o
            | ContinuingDatumConstr (_, ops) -> List.iter use_operand ops
            | ContinuingDatumFrom (datum_id, replacements) ->
                use datum_id;
                List.iter (fun r -> use_operand r.replace_value) replacements
            | ContinuingValue (a, b, c) ->
                use_operand a; use_operand b; use_operand c)
          clauses
  and perform st = function
    | PerformParagraph _ | PerformThru _ -> ()
    | PerformVarying { varying; from; by; until; body } ->
        use_operand from.node;
        use_operand by.node;
        intro varying (write_loc prog st 0);
        use_cond until.node;
        stmts body
    | PerformUntil { until; body } -> use_cond until.node; stmts body
    | PerformTimes { count; body } -> use_operand count.node; stmts body
    | PerformVaryingMap { key_var; value_var; map_name; body } ->
        use map_name;
        intro key_var (occ_binder_loc prog st key_var);
        intro value_var (occ_binder_loc prog st value_var);
        stmts body
    | PerformTestAfter inner -> perform st inner
  in
  let proc = prog.procedure.node in
  List.iter
    (fun (p : paragraph node) -> List.iter stmts p.node.sentences)
    proc.paragraphs;
  List.iter
    (fun (ep : entry_point node) -> List.iter stmts ep.node.entry_sentences)
    proc.entry_points;
  (!intros, !used)

(* ---------- flow walk ---------- *)

let dest_names_of_op = function
  | OpIdentifier id | OpArrayAccess (id, _) -> [ id ]
  | _ -> []

let rec stmts ctx env ss = List.fold_left (fun (e, alive) st ->
  if not alive then (e, alive)
  else stmt ctx e st) (env, true) ss

and stmt ctx env st =
  let prog = ctx.prog in
  let sloc = st.loc in
  let wl i = write_loc prog st i in
  let oloc op = op_loc prog sloc op in
  let iloc id = id_loc prog sloc id in
  let opt_stmts e = function None -> (e, true) | Some ss -> stmts ctx e ss in
  match st.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      let env = cond ctx env condition.loc condition.node [] in
      let (e1, a1) = stmts ctx env then_stmts in
      let (e2, a2) =
        match else_stmts with
        | Some ss -> stmts ctx env ss
        | None -> (env, true)
      in
      let merged =
        if a1 && a2 then merge_env e1 e2 else if a1 then e1 else if a2 then e2 else merge_env e1 e2
      in
      (* Both arms are checked for source errors, but a statically
         unreachable write cannot become a reaching definition. *)
      (match condition.node with
       | CondCompare ({node=AEOperand (OpInteger x); _}, Equal,
                      {node=AEOperand (OpInteger y); _}) ->
           if x = y then (e1, a1) else (e2, a2)
       | _ -> (merged, a1 || a2))
  | EvaluateStmt { expr; when_clauses; when_other } ->
      let env = check_read ctx env (iloc expr) expr [] in
      let outs =
        List.map
          (fun (vc, body) ->
            let e = voc ctx env vc.loc vc.node in
            stmts ctx e body)
          when_clauses
      in
      let (eo, ao) = opt_stmts env when_other in
      let all = outs @ [ (eo, ao); (env, true) ] in
      let merged =
        List.fold_left (fun acc (e, _) -> merge_env acc e) [] all
      in
      (merged, List.exists snd all)
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      let env = check_read ctx env (iloc scrutinee) scrutinee [] in
      let outs =
        List.map
          (fun arm ->
            let e = env in
            let e =
              List.fold_left
                (fun e b ->
                  if is_skip ctx b || b = "_" then e
                  else (
                    note_executed ctx b sloc;
                    shadow_binding e { b_spell = b; b_loc = sloc; b_kind = Match_b }))
                e arm.arm_binds
            in
            stmts ctx e arm.arm_stmts)
          arms
      in
      let (eo, ao) = opt_stmts env when_other in
      let all = outs @ [ (eo, ao); (env, true) ] in
      let merged = List.fold_left (fun acc (e, _) -> merge_env acc e) [] all in
      let bind_uppers =
        List.concat_map (fun arm -> List.map up arm.arm_binds) arms
      in
      let merged =
        List.fold_left
          (fun e u ->
            match List.assoc_opt u env with
            | Some bs -> (u, bs) :: List.remove_assoc u e
            | None ->
                if not ao && List.for_all (fun (out, live) ->
                     not live || lookup out u <> []) outs then
                  let bs = List.map (fun b -> {b with b_kind = Implicit}) (lookup merged u) in
                  (u, bs) :: List.remove_assoc u e
                else remove_upper e u)
          merged bind_uppers
      in
      (merged, List.exists snd all)
  | PerformStmt p -> perform ctx env st p
  | MoveStmt (src, dest) ->
      let dests = dest_names_of_op dest in
      let env = operand ctx env (oloc src.node) src.node dests in
      (operand_write ctx env (wl 0) dest, true)
  | MoveDisclosureStmt (src, _) ->
      (operand ctx env (oloc src.node) src.node [], true)
  | MoveCorresponding (g1, g2, _) ->
      let env = check_read ctx env (iloc g1) g1 [ g2 ] in
      let env = check_read ctx env (iloc g2) g2 [ g2 ] in
      (check_write ctx env (wl 0) g2, true)
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      let dests = dest_names_of_op dest in
      let env = operand ctx env (oloc source.node) source.node dests in
      let env = operand_write ctx env (wl 0) dest in
      let (e1, _) = opt_stmts env on_size_error in
      let (e2, _) = opt_stmts env not_on_size_error in
      (merge_env (merge_env env e1) e2, true)
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
      let dests = dest :: extra_dests in
      let env = arith ctx env expr.loc expr.node dests in
      let env = check_write ctx env (wl 0) dest in
      let env =
        List.fold_left
          (fun e (i, d) -> check_write ctx e (wl (i + 1)) d)
          env (List.mapi (fun i d -> (i, d)) extra_dests)
      in
      let (e1, _) = opt_stmts env on_size_error in
      let (e2, _) = opt_stmts env not_on_size_error in
      (merge_env (merge_env env e1) e2, true)
  | InspectStmt { target; tallying; for_what } ->
      let env = check_read ctx env (iloc target) target [ tallying ] in
      let env = check_write ctx env (wl 1) tallying in
      let env =
        match for_what with
        | InspectIdentifier id | InspectAnyAsset id | InspectAll id ->
            check_read ctx env (iloc id) id [ tallying ]
      in
      (env, true)
  | InspectReplacingStmt { target; search; replacement; _ } ->
      let env = operand ctx env (oloc search) search [ target ] in
      let env = operand ctx env (oloc replacement) replacement [ target ] in
      (check_write ctx env (wl 0) target, true)
  | ValidateStmt v -> (validate_walk ctx env sloc v, true)
  | AssertStmt a -> (assert_walk ctx env sloc a, true)
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt ->
      (env, false)
  | ExitPerformStmt | ExitPerformCycleStmt -> (env, false)
  | ContinueStmt -> (env, true)
  | DisplayStmt op -> (operand ctx env (oloc op) op [], true)
  | StringStmt s ->
      let dests =
        s.target :: (match s.string_pointer with Some p -> [ p ] | None -> [])
      in
      let env =
        List.fold_left
          (fun e (src, delim) ->
            let e = operand ctx e (oloc src) src dests in
            match delim with
            | Some (DelimitedBy d) -> operand ctx e (oloc d) d dests
            | Some DelimitedSize | None -> e)
          env s.sources
      in
      let env = check_write ctx env (wl 0) s.target in
      let env =
        match s.string_pointer with
        | Some p -> check_write ctx env (wl 1) p
        | None -> env
      in
      (env, true)
  | UnstringStmt u ->
      let dests =
        u.targets
        @ (match u.unstring_pointer with Some p -> [ p ] | None -> [])
        @ (match u.tallying with Some t -> [ t ] | None -> [])
      in
      let env = operand ctx env (oloc u.source) u.source dests in
      let env =
        List.fold_left (fun e d -> operand ctx e (oloc d) d dests) env u.delimiters
      in
      let env =
        List.fold_left
          (fun e (i, t) -> check_write ctx e (wl i) t)
          env (List.mapi (fun i t -> (i, t)) u.targets)
      in
      let env =
        match u.unstring_pointer with
        | Some p -> check_write ctx env (wl (List.length u.targets)) p
        | None -> env
      in
      let env =
        match u.tallying with
        | Some t ->
            let n = List.length u.targets in
            let idx = if u.unstring_pointer = None then n else n + 1 in
            check_write ctx env (wl idx) t
        | None -> env
      in
      (env, true)
  | SetStmt (SetIndex (id, value)) ->
      let env = operand ctx env (oloc value) value [ id ] in
      let env = check_write ctx env (wl 0) id in
      (* An exact SET is an installation like any other write: it
         re-registers the declared-at location for later references
         (R11-SET-READ/WRITE), even over a loop binder. *)
      let env =
        if is_skip ctx id then env
        else
          add_binding env { b_spell = id; b_loc = wl 0; b_kind = Implicit }
      in
      (env, true)
  | SetStmt (SetCondition _) -> (env, true)
  | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses }) ->
      let env = check_read ctx env (iloc table_name) table_name [] in
      let env =
        match varying with
        | Some v ->
            (* SEARCH VARYING writes the index, including when a
               surrounding VARYING temporarily hid an implicit item. *)
            if List.exists (fun b -> b.b_kind = Varying_b && b.b_spell = v)
                 (lookup env (up v)) then
              List.iter (fun b ->
                if same b.b_spell v && b.b_spell <> v then
                  record84 ctx b.b_loc b.b_spell v (wl 0))
                ctx.hidden_items;
            check_write ctx env (wl 0) v
        | None -> env
      in
      let outs =
        List.map
          (fun (w, body) ->
            let e = cond ctx env w.loc w.node [] in
            stmts ctx e body)
          when_clauses
      in
      let (ea, _) = stmts ctx env at_end in
      let merged =
        List.fold_left (fun acc (e, _) -> merge_env acc e) ea outs
      in
      (merged, true)
  | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
      let env = check_read ctx env (iloc table_name) table_name [] in
      let w, body = when_clause in
      let env' = cond ctx env w.loc w.node [] in
      let (e1, _) = stmts ctx env' body in
      let (e2, _) = stmts ctx env at_end in
      (merge_env e1 e2, true)
  | CallStmt c ->
      let dests = match c.returning with Some r -> [ r ] | None -> [] in
      let env =
        List.fold_left (fun e op -> operand ctx e (oloc op) op dests) env c.using_params
      in
      let env =
        match c.returning with
        | Some r -> check_write ctx env (wl 0) r
        | None -> env
      in
      (env, true)
  | GobackStmt ret ->
      let env =
        match ret with
        | Some op -> operand ctx env (oloc op) op []
        | None -> env
      in
      (env, false)

and operand ctx env at_loc op dests =
  match op with
  | OpIdentifier id -> check_read ctx env at_loc id dests
  | OpArrayAccess (arr, idxs) ->
      let env = check_read ctx env at_loc arr dests in
      List.fold_left
        (fun e o -> operand ctx e (op_loc ctx.prog at_loc o) o dests)
        env idxs
  | OpQualifiedArray (_, _, idxs) ->
      List.fold_left
        (fun e o -> operand ctx e (op_loc ctx.prog at_loc o) o dests)
        env idxs
  | OpFunctionCall (_, args) ->
      List.fold_left (fun e o -> operand ctx e at_loc o dests) env args
  | OpQualified _ | OpQualifiedMulti _ | OpLiteral _ | OpInteger _ | OpBool _
  | OpDecimal _ ->
      env

and operand_write ctx env at_loc = function
  | OpIdentifier id -> check_write ctx env at_loc id
  | OpArrayAccess (arr, idxs) ->
      let env = check_write ctx env at_loc arr in
      List.fold_left
        (fun e o -> operand ctx e (op_loc ctx.prog at_loc o) o [])
        env idxs
  | OpQualifiedArray (_, _, idxs) ->
      List.fold_left
        (fun e o -> operand ctx e (op_loc ctx.prog at_loc o) o [])
        env idxs
  | OpQualified _ | OpQualifiedMulti _ | OpFunctionCall _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      env

and arith ctx env at_loc node dests =
  match node with
  | AEOperand op -> operand ctx env (op_loc ctx.prog at_loc op) op dests
  | AEBinary (l, _, r) ->
      let env = arith ctx env l.loc l.node dests in
      arith ctx env r.loc r.node dests
  | AELengthOf id -> check_read ctx env (id_loc ctx.prog at_loc id) id dests

and cond ctx env at_loc node dests =
  match node with
  | CondCompare (l, _, r) ->
      let env = arith ctx env l.loc l.node dests in
      arith ctx env r.loc r.node dests
  | CondIdentifier _ | CondQualified _ | CondTrue | CondFalse -> env
  | CondContains (a, b) ->
      let env = check_read ctx env (id_loc ctx.prog at_loc a) a dests in
      check_read ctx env (id_loc ctx.prog at_loc b) b dests
  | CondContainsOp (a, o) ->
      let env = check_read ctx env (id_loc ctx.prog at_loc a) a dests in
      operand ctx env (op_loc ctx.prog at_loc o) o dests
  | CondIn (o, a) ->
      let env = operand ctx env (op_loc ctx.prog at_loc o) o dests in
      check_read ctx env (id_loc ctx.prog at_loc a) a dests
  | CondNot c -> cond ctx env c.loc c.node dests
  | CondAnd (a, b) | CondOr (a, b) ->
      let env = cond ctx env a.loc a.node dests in
      cond ctx env b.loc b.node dests

and voc ctx env at_loc node =
  match node with
  | ValueCond o -> operand ctx env (op_loc ctx.prog at_loc o) o []
  | Condition c -> cond ctx env c.loc c.node []
  | RangeCond (a, b) ->
      let env = operand ctx env (op_loc ctx.prog at_loc a) a [] in
      operand ctx env (op_loc ctx.prog at_loc b) b []

and validate_walk ctx env at_loc = function
  | ValidateSignature id -> check_read ctx env (id_loc ctx.prog at_loc id) id []
  | ValidateSignatureThreshold t ->
      let env =
        List.fold_left
          (fun e id -> check_read ctx e (id_loc ctx.prog at_loc id) id [])
          env t.threshold_signers
      in
      let env =
        match t.threshold_present_flags with
        | Some ids ->
            List.fold_left
              (fun e id -> check_read ctx e (id_loc ctx.prog at_loc id) id [])
              env ids
        | None -> env
      in
      operand ctx env (op_loc ctx.prog at_loc t.threshold_at_least) t.threshold_at_least []
  | ValidateTimeAfter id | ValidateTimeBefore id | ValidateRangeEndAfter id ->
      check_read ctx env (id_loc ctx.prog at_loc id) id []

and assert_walk ctx env at_loc = function
  | AssertWithReason (a, _) -> assert_walk ctx env at_loc a
  | AssertOutputHasValue (_, id) | AssertOutputAtScriptHash (_, id)
  | AssertOutputHasDatum (_, id) | AssertOutputMatches (_, id)
  | AssertMintedValue id | AssertTxInputAtScriptHash id ->
      check_read ctx env (id_loc ctx.prog at_loc id) id []
  | AssertOutputDatumConstr (_, _, ops) ->
      List.fold_left
        (fun e o -> operand ctx e (op_loc ctx.prog at_loc o) o [])
        env ops
  | AssertOutputDatumFrom (_, datum_id, replacements) ->
      let env = check_read ctx env (id_loc ctx.prog at_loc datum_id) datum_id [] in
      List.fold_left
        (fun e r -> operand ctx e (op_loc ctx.prog at_loc r.replace_value) r.replace_value [])
        env replacements
  | AssertContinuingOutput (_, script_hash, clauses) ->
      let env =
        check_read ctx env (id_loc ctx.prog at_loc script_hash) script_hash []
      in
      List.fold_left
        (fun e -> function
          | ContinuingCount o -> operand ctx e (op_loc ctx.prog at_loc o) o []
          | ContinuingDatumConstr (_, ops) ->
              List.fold_left
                (fun e2 o -> operand ctx e2 (op_loc ctx.prog at_loc o) o [])
                e ops
          | ContinuingDatumFrom (datum_id, replacements) ->
              let e = check_read ctx e (id_loc ctx.prog at_loc datum_id) datum_id [] in
              List.fold_left
                (fun e2 r -> operand ctx e2 (op_loc ctx.prog at_loc r.replace_value) r.replace_value [])
                e replacements
          | ContinuingValue (a, b, c) ->
              let e = operand ctx e (op_loc ctx.prog at_loc a) a [] in
              let e = operand ctx e (op_loc ctx.prog at_loc b) b [] in
              operand ctx e (op_loc ctx.prog at_loc c) c [])
        env clauses

and fixpoint_body ctx env ss =
  let rec iter n start =
    let (out, _) = stmts ctx start ss in
    let merged = merge_env start out in
    if n <= 0 || String.equal (env_key merged) (env_key start) then merged
    else iter (n - 1) merged
  in
  iter 4 env

and perform ctx env st = function
  | PerformParagraph name -> (perform_paras ctx env [ name ], true)
  | PerformThru { from_para; to_para } ->
      let names = thru_range ctx from_para to_para in
      (perform_paras ctx env names, true)
  | PerformVarying { varying; from; by; until; body } ->
      let env = operand ctx env (op_loc ctx.prog from.loc from.node) from.node [] in
      let env = operand ctx env (op_loc ctx.prog by.loc by.node) by.node [] in
      let bloc = write_loc ctx.prog st 0 in
      note_executed ctx varying bloc;
      let benv =
        if is_skip ctx varying then env
        else shadow_binding env { b_spell = varying; b_loc = bloc; b_kind = Varying_b }
      in
      let _ = cond ctx benv until.loc until.node [] in
      let saved = ctx.hidden_items in
      ctx.hidden_items <-
        List.filter (fun b -> b.b_kind = Implicit) (lookup env (up varying)) @ saved;
      let out = fixpoint_body ctx benv body in
      ctx.hidden_items <- saved;
      (merge_env env out, true)
  | PerformUntil { until; body } ->
      let out = fixpoint_body ctx env body in
      let _ = cond ctx (merge_env env out) until.loc until.node [] in
      (merge_env env out, true)
  | PerformTimes { count; body } ->
      let env = operand ctx env (op_loc ctx.prog count.loc count.node) count.node [] in
      let out = fixpoint_body ctx env body in
      (match count.node with
       | OpInteger 0 -> env, true
       | _ -> merge_env env out, true)
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      let env = check_read ctx env (id_loc ctx.prog st.loc map_name) map_name [] in
      let benv = env in
      note_executed ctx key_var (occ_binder_loc ctx.prog st key_var);
      note_executed ctx value_var (occ_binder_loc ctx.prog st value_var);
      let benv =
        if is_skip ctx key_var then benv
        else
          shadow_binding benv
            { b_spell = key_var; b_loc = occ_binder_loc ctx.prog st key_var; b_kind = Map_b }
      in
      let benv =
        if is_skip ctx value_var then benv
        else
          shadow_binding benv
            { b_spell = value_var; b_loc = occ_binder_loc ctx.prog st value_var; b_kind = Map_b }
      in
      let out = fixpoint_body ctx benv body in
      let restored =
        List.fold_left
          (fun e n ->
            let u = up n in
            match List.assoc_opt u env with
            | Some bs -> (u, bs) :: List.remove_assoc u e
            | None -> remove_upper e u)
          out [ key_var; value_var ]
      in
      (merge_env env restored, true)
  | PerformTestAfter inner -> perform ctx env st inner

and thru_range ctx from_para to_para =
  let paras = ctx.prog.procedure.node.paragraphs in
  let rec from_list acc = function
    | [] -> List.rev acc
    | (p : paragraph node) :: _ when same p.node.name from_para -> List.rev acc @ (p :: [])
    | p :: rest -> from_list (acc @ [ p ]) rest
  in
  let all = from_list [] paras in
  let rec collect acc = function
    | [] -> acc
    | (p : paragraph node) :: rest ->
        let acc = acc @ [ p.node.name ] in
        if same p.node.name to_para then acc else collect acc rest
  in
  let rec drop_to = function
    | [] -> []
    | (p : paragraph node) :: rest ->
        if same p.node.name from_para then p :: rest else drop_to rest
  in
  let _ = all in
  collect [] (drop_to paras)

and perform_paras ctx env names =
  List.fold_left
    (fun e (idx, name) ->
      let key = up name ^ "\x00" ^ env_key e in
      match List.assoc_opt key !(ctx.cache) with
      | Some delta -> merge_env e delta
      | None ->
          (match List.assoc_opt (up name) ctx.para_map with
          | None -> e
          | Some (p : paragraph node) ->
              if List.mem (up name) !(ctx.on_stack) then e
              else (
                ctx.on_stack := up name :: !(ctx.on_stack);
                let saved_performed = ctx.performed_now in
                ctx.performed_now <- saved_performed || idx = 0;
                if not (List.mem (up name) !(ctx.reached)) then
                  ctx.reached := up name :: !(ctx.reached);
                let (out, _) =
                  List.fold_left
                    (fun (e2, alive) sentence ->
                      if not alive then (e2, alive)
                      else stmts ctx e2 sentence)
                    (e, true) p.node.sentences
                in
                ctx.performed_now <- saved_performed;
                ctx.on_stack :=
                  List.filter (fun x -> x <> up name) !(ctx.on_stack);
                let delta = implicit_delta e (implicit_only out) in
                ctx.cache := (key, delta) :: !(ctx.cache);
                merge_env e delta)))
    env (List.mapi (fun i n -> (i, n)) names)

let analyze_para_seq ctx env sentences =
  List.fold_left
    (fun (e, alive) sentence ->
      if not alive then (e, alive) else stmts ctx e sentence)
    (env, true) sentences

let validate prog =
  let decls =
    Transform_context.cbl77_collect_decls prog.data.node.working_storage
      prog.data.node.linkage_records
  in
  let skip_upper = skip_uppers prog decls in
  let is_skip_name name =
    name = "" || up name = "TRUE" || up name = "FALSE" || up name = "OMITTED"
    || List.mem (up name) skip_upper
  in
  let intros, used_exact = collect_intros_and_used prog is_skip_name in
  let para_map =
    List.map (fun (p : paragraph node) -> (up p.node.name, p))
      prog.procedure.node.paragraphs
  in
  let ctx =
    {
      prog;
      decl_upper = skip_upper;
      skip_upper;
      intros;
      used_exact;
      para_map;
      flow_mode = true;
      performed_now = false;
      hidden_items = []; executed = ref [];
      reached = ref [];
      on_stack = ref [];
      cache = ref [];
      deferred = None;
    }
  in
  let proc = prog.procedure.node in
  (* Entry flow: first paragraph, then fall-through while alive. *)
  let paras = proc.paragraphs in
  let rec flow_chain env = function
    | [] -> ()
    | (p : paragraph node) :: rest ->
        if not (List.mem (up p.node.name) !(ctx.reached)) then
          ctx.reached := up p.node.name :: !(ctx.reached);
        let saved = ctx.performed_now in
        ctx.performed_now <- false;
        let (out, alive) = analyze_para_seq ctx env p.node.sentences in
        ctx.performed_now <- saved;
        if alive then flow_chain (implicit_only out) rest
  in
  (match paras with [] -> () | _ -> flow_chain [] paras);
  List.iter
    (fun (ep : entry_point node) ->
      let saved = ctx.performed_now in
      ctx.performed_now <- false;
      ignore (analyze_para_seq ctx [] ep.node.entry_sentences);
      ctx.performed_now <- saved)
    proc.entry_points;
  (* Sweep paragraphs no flow reached: CBL-84 only, no BE-CPS-WF. *)
  ctx.flow_mode <- false;
  List.iter
    (fun (p : paragraph node) ->
      if not (List.mem (up p.node.name) !(ctx.reached)) then (
        ctx.reached := up p.node.name :: !(ctx.reached);
        let saved = ctx.performed_now in
        ctx.performed_now <- false;
        ignore (analyze_para_seq ctx [] p.node.sentences);
        ctx.performed_now <- saved))
    paras;
  raise_deferred ctx
