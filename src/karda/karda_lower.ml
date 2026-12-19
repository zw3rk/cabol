(** Karda lowering: purpose combinators, script parameters and the
    [Cardano_ir.program], then the single backend path
    [Cardano_ir] -> CPS -> [Compile.compile_from_cps] (No_fields).

    The purpose prelude decodes the datum, the redeemer and (when the logic
    uses it) the script subject exactly once, binds them under the declared
    codecs, and applies the logic lambda; its Boolean result becomes the
    validator's single [ERequire]. *)

open Karda_ast
module IR = Cabol_backend.Cardano_ir
module Lower = Cabol_backend.Cardano_ir_lower
module D = Cabol_backend.Diagnostic
module SC = Cabol_kernel.Script_context
module C = Karda_check

let language_id = "karda"

(* ------------------------------------------------------------------ *)
(* Refusals -> diagnostics                                             *)
(* ------------------------------------------------------------------ *)

let diagnostic_of_refusal code span message help =
  D.error ~code ~message ~primary:span ?help ~origin:D.Parser
    ~language_id ()

(** Run [f]; a located [Refuse] becomes a one-element diagnostic list. *)
let guarded f =
  try Ok (f ())
  with Refuse (code, span, message, help) ->
    Error [ diagnostic_of_refusal code span message help ]

(* ------------------------------------------------------------------ *)
(* Name usage (lazy subject binding)                                   *)
(* ------------------------------------------------------------------ *)

let rec uses name (e : expr) =
  match e with
  | Name (n :: _, _) -> n = name
  | Name ([], _) | Int _ | Bool _ | Bytes _ | Str _ | Sym _ | Empty _ -> false
  | Monad (_, x, _) | Derived (_, _, x, _) | Assign (_, x, _) -> uses name x
  | Dyad (_, a, b, _) | Each (a, b, _) -> uses name a || uses name b
  | App (f, xs, _) -> uses name f || List.exists (uses name) xs
  | Lambda (_, xs, _) | Cond (xs, _) | Block (xs, _) | List (xs, _) ->
      List.exists (uses name) xs

(* ------------------------------------------------------------------ *)
(* Program assembly                                                    *)
(* ------------------------------------------------------------------ *)

let prelude_names = ("k_datum", "k_redeemer", "k_own")

let build_program ~share_reductions ?(check_policy = IR.Strict_lengths) (c : C.checked) :
    IR.program =
  let v = c.C.c_vspec in
  match v.C.v_arms with
  | _ :: _ ->
      (* A multi-purpose validator: the purpose tag selects the arm at
         run time; each arm carries its own datum/redeemer/subject
         prelude around an [ERequire] of the arm logic. *)
      let arms, fns = C.dispatch_arms ~share_reductions c in
      let sp = v.C.v_span in
      { IR.prog_name = c.C.c_name;
        purpose = None;
        script_params = c.C.c_params;
        check_policy;
        source_path = c.C.c_path;
        fns;
        body = IR.EDispatch (arms, sp) }
  | [] ->
  let ps, body, _ = v.C.v_logic in
  let sp = v.C.v_span in
  let datum_n, redeemer_n, own_n = prelude_names in
  let used p = List.exists (uses p) body && List.mem p ps in
  (* Positional logic parameters after [tx]: datum?, redeemer?, subject. *)
  let param_at i = List.nth_opt ps i in
  let kvs = ref [] and binds = ref [] in
  let push kv = kvs := !kvs @ [ kv ] in
  let bind x ty e = binds := !binds @ [ (x, ty, e) ] in
  (match v.C.v_purpose with
  | None -> ()
  | Some purpose -> (
      (match v.C.v_datum with
      | Some dty ->
          bind datum_n dty (IR.EDatum (dty, sp));
          push (C.scalar_kv datum_n dty sp)
      | None -> ());
      (match v.C.v_redeemer with
      | Some rty ->
          bind redeemer_n rty (IR.ERedeemer (rty, sp));
          push (C.scalar_kv redeemer_n rty sp)
      | None -> ());
      let subject_wanted =
        match param_at (List.length !kvs + 1) with
        | Some p -> used p
        | None -> false
      in
      match purpose with
      | SC.Spending ->
          if subject_wanted then bind own_n IR.THash28 (IR.EOwnScriptHash sp);
          push (C.scalar_kv own_n IR.THash28 sp)
      | SC.Minting ->
          if subject_wanted then
            bind own_n IR.THash28
              (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp));
          push (C.scalar_kv own_n IR.THash28 sp)
      | SC.Rewarding | SC.Certifying | SC.Voting | SC.Proposing ->
          if subject_wanted then bind own_n IR.TOpaqueData (IR.EScriptSubject sp);
          push (C.scalar_kv own_n IR.TOpaqueData sp)));
  (* A parameter the logic never names stays unbound: drop its prelude. *)
  let logic, fns = C.elab_logic ~share_reductions c !kvs in
  let guard = IR.ERequire (logic, sp) in
  let unit_t = IR.TUnit in
  let core = IR.ELet ("k_ok", unit_t, guard, IR.EUnit sp, sp) in
  let wrapped =
    List.fold_right
      (fun (x, ty, e) acc -> IR.ELet (x, ty, e, acc, sp))
      !binds core
  in
  { IR.prog_name = c.C.c_name;
    purpose = v.C.v_purpose;
    script_params = c.C.c_params;
    check_policy;
    source_path = c.C.c_path;
    fns;
    body = wrapped }

(** Source text -> [Cardano_ir.program] (parse, check, assemble, validate). *)
let elaborate ~share_reductions ?check_policy ~(path : string) (src : string) :
    (IR.program, D.t list) result =
  match
    guarded (fun () ->
        let m = Karda_parse.parse_module ~path src in
        let c = C.check_module m in
        build_program ~share_reductions ?check_policy c)
  with
  | Error _ as e -> e
  | Ok prog -> (
      match IR.validate prog with
      | Ok () -> Ok prog
      | Error ds -> Error ds)

let program_of_source ?check_policy ~path src =
  elaborate ~share_reductions:false ?check_policy ~path src

(* ------------------------------------------------------------------ *)
(* Deployment sidecar (SUB-PARAM-1)                                    *)
(* ------------------------------------------------------------------ *)

let shape_of_ty = function
  | IR.THash28 ->
      (Cabol_backend.Apply_params.Bytes_data (Some 28),
       "is declared pkh (28 bytes)")
  | IR.THash32 ->
      (Cabol_backend.Apply_params.Bytes_data (Some 32),
       "is declared bytes32 (32 bytes)")
  | IR.TBytes | IR.TAssetName ->
      (Cabol_backend.Apply_params.Bytes_data None, "is declared bytes")
  | IR.TInt | IR.TPosixTime ->
      (Cabol_backend.Apply_params.Integer_data, "is declared int")
  | _ -> (Cabol_backend.Apply_params.Any_data, "")

(** Bind a [--params] sidecar against the declared parameters: values
    checked against the declared types, returned as [(name, Data)]. *)
let bind_sidecar (prog : IR.program) ~sidecar:(path, text) :
    ((string * Cabol_uplc.Uplc_ast.data) list, D.t list) result =
  let module AP = Cabol_backend.Apply_params in
  let declared = List.map fst prog.IR.script_params in
  match AP.parse_and_bind ~declared ~path ~text with
  | Error ds -> Error ds
  | Ok bound -> (
      let expect =
        List.map
          (fun (n, ty) ->
            let shape, label = shape_of_ty ty in
            { AP.pe_name = n; pe_shape = shape; pe_label = label })
          prog.IR.script_params
      in
      match AP.check_types ~sidecar:(path, text) ~expect bound with
      | _ :: _ as ds -> Error ds
      | [] ->
          Ok
            (List.filter_map
               (fun (p : Cabol_backend.Backend_config.script_param) ->
                 Option.map
                   (fun d -> (p.Cabol_backend.Backend_config.sp_name, d))
                   p.Cabol_backend.Backend_config.sp_data)
               bound))

(* ------------------------------------------------------------------ *)
(* Compilation                                                         *)
(* ------------------------------------------------------------------ *)

(** Key the D2 bit off the effective level, as the CABOL route does:
    [merge] never sets it, the backend drops the D2-eligible kind
    probes only at O3. *)
let cabol_checks_for_level requested_optimization cabol_checks =
  Option.map
    (Cabol_common.Check_policy.with_d2_for_level
       (Option.value requested_optimization
          ~default:(Cabol_backend.Backend_config.default ()).optimization))
    cabol_checks

let compile_program ?requested_optimization ?params_sidecar ?debug_labels
    ?config ?cabol_checks (prog : IR.program) :
    (Cabol_backend.Compile.compile_outcome, D.t list) result =
  let params =
    match params_sidecar with
    | None -> Ok None
    | Some sc -> (
        match bind_sidecar prog ~sidecar:sc with
        | Ok p -> Ok (Some p)
        | Error ds -> Error ds)
  in
  match params with
  | Error ds -> Error ds
  | Ok params ->
      let cabol_checks =
        cabol_checks_for_level requested_optimization cabol_checks
      in
      Lower.compile ?requested_optimization ?params ?debug_labels
        ?cabol_checks
        (Option.value config
           ~default:(Cabol_backend.Backend_config.default ()))
        prog

let compile_source ?requested_optimization ?params_sidecar ?debug_labels
    ?config ?check_policy ?cabol_checks ~(path : string) (src : string) :
    (Cabol_backend.Compile.compile_outcome, D.t list) result =
  let level = Option.value requested_optimization ~default:Cabol_common.Optimization_level.default in
  let share_reductions = level = Cabol_common.Optimization_level.O3 in
  match elaborate ~share_reductions ?check_policy ~path src with
  | Error ds -> Error ds
  | Ok prog ->
      compile_program ?requested_optimization ?params_sidecar ?debug_labels
        ?config ?cabol_checks prog

(** Parse and check without a backend run: diagnostics only. *)
let check_source ?check_policy ~(path : string) (src : string) : D.t list =
  match program_of_source ?check_policy ~path src with
  | Error ds -> ds
  | Ok prog -> (
      match IR.unconditional_accept_warning prog with
      | Some w -> [ w ]
      | None -> [])
