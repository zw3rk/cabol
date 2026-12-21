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
      { IR.prog_name = c.C.c_name; language_id = Some "karda";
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
  { IR.prog_name = c.C.c_name; language_id = Some "karda";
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

(* ------------------------------------------------------------------ *)
(* Authentic foreign (uplcrane) programs: [Fn: "lib" 2: ("sym"; "cif")] *)
(* ------------------------------------------------------------------ *)

module Backend_config = Cabol_backend.Backend_config
module Foreign_ffi = Cabol_backend.Foreign_ffi

exception Ffi_refuse of D.t

let ffi_refuse ~path ~line ~code msg =
  raise
    (Ffi_refuse
       (Cabol_backend.Ffi_program.diag ~language_id ~filename:path ~line
          ~code msg))

type ffi_scan = {
  fs_decls : (string * string * string * string * int) list;
      (** [(name, lib, symbol, cif, line)] in source order. *)
  fs_target : Backend_config.target option;
  fs_stmts : (string * int) list; (** [(statement text, line)] *)
}

type fp = { s : string; mutable i : int; line : int; path : string }

let fp_ws p =
  while p.i < String.length p.s && (p.s.[p.i] = ' ' || p.s.[p.i] = '\t')
  do
    p.i <- p.i + 1
  done

let fp_peek p =
  if p.i < String.length p.s then Some p.s.[p.i] else None

let fp_fail p msg = ffi_refuse ~path:p.path ~line:p.line ~code:"KARD-EFFI1" msg

let fp_char p c =
  fp_ws p;
  match fp_peek p with
  | Some x when x = c -> p.i <- p.i + 1
  | _ -> fp_fail p (Printf.sprintf "expected %C in foreign syntax" c)

let fp_name p =
  fp_ws p;
  let start = p.i in
  let is_alpha c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
  in
  (match fp_peek p with
  | Some c when is_alpha c -> ()
  | _ -> fp_fail p "expected a name");
  while
    p.i < String.length p.s
    && (is_alpha p.s.[p.i]
        || (p.s.[p.i] >= '0' && p.s.[p.i] <= '9'))
  do
    p.i <- p.i + 1
  done;
  String.sub p.s start (p.i - start)

let fp_int p =
  fp_ws p;
  let start = p.i in
  while
    p.i < String.length p.s && p.s.[p.i] >= '0' && p.s.[p.i] <= '9'
  do
    p.i <- p.i + 1
  done;
  if p.i = start then fp_fail p "expected an integer literal";
  Z.of_string (String.sub p.s start (p.i - start))

let fp_string p =
  fp_ws p;
  (match fp_peek p with
  | Some '"' -> p.i <- p.i + 1
  | _ -> fp_fail p "expected a string literal");
  let buf = Buffer.create 16 in
  let rec go () =
    match fp_peek p with
    | None -> fp_fail p "unterminated string literal"
    | Some '"' -> p.i <- p.i + 1
    | Some '\\' -> (
        p.i <- p.i + 1;
        match fp_peek p with
        | Some 'n' -> Buffer.add_char buf '\n'; p.i <- p.i + 1
        | Some 't' -> Buffer.add_char buf '\t'; p.i <- p.i + 1
        | Some c -> Buffer.add_char buf c; p.i <- p.i + 1
        | None -> fp_fail p "unterminated string literal")
    | Some c -> Buffer.add_char buf c; p.i <- p.i + 1; go ()
  in
  go ();
  Buffer.contents buf

let fp_end p =
  fp_ws p;
  if p.i < String.length p.s then fp_fail p "unexpected trailing text"

let parse_ffi_decl_line ~path ~line text :
    (string * string * string * string) option =
  let is_decl_start =
    try
      let p = { s = text; i = 0; line; path } in
      ignore (fp_name p);
      fp_char p ':';
      ignore (fp_string p);
      fp_ws p;
      fp_peek p = Some '2'
    with Ffi_refuse _ -> false
  in
  if not is_decl_start then None
  else
    let p = { s = text; i = 0; line; path } in
    let name = fp_name p in
    fp_char p ':';
    let lib = fp_string p in
    fp_char p '2';
    fp_char p ':';
    fp_char p '(';
    let sym = fp_string p in
    fp_char p ';';
    let cif = fp_string p in
    fp_char p ')';
    fp_end p;
    Some (name, lib, sym, cif)

let ffi_target_of_line text =
  let t = String.trim text in
  let word_after prefix =
    if String.length t >= String.length prefix
       && String.sub t 0 (String.length prefix) = prefix
    then
      let rest = String.trim (String.sub t (String.length prefix)
                       (String.length t - String.length prefix)) in
      let w =
        match String.index_opt rest ' ' with
        | Some i -> String.sub rest 0 i
        | None -> rest
      in
      Backend_config.target_of_string_opt w
    else None
  in
  match word_after "--target" with
  | Some _ as r -> r
  | None -> word_after "--target="

let scan_ffi ~path src : ffi_scan option =
  let lines = String.split_on_char '\n' src in
  let decls = ref [] and target = ref None and stmts = ref [] in
  let line_no = ref 0 in
  let handle_line raw =
    incr line_no;
    let text = String.trim raw in
    if text <> "" then
      match parse_ffi_decl_line ~path ~line:!line_no text with
      | Some (name, lib, sym, cif) ->
          decls := !decls @ [ (name, lib, sym, cif, !line_no) ]
      | None -> (
          match ffi_target_of_line text with
          | Some t -> target := Some t
          | None ->
              let pieces =
                Cabol_backend.Ffi_program.split_top_level ';' text
              in
              List.iter
                (fun piece ->
                  let piece = String.trim piece in
                  if piece <> "" then
                    stmts := !stmts @ [ (piece, !line_no) ])
                pieces)
  in
  List.iter handle_line lines;
  if !decls = [] then None
  else Some { fs_decls = !decls; fs_target = !target; fs_stmts = !stmts }

let resolve_ffi ~path ~cfg_target (scan : ffi_scan) :
    (Backend_config.target * Cabol_backend.Ffi_program.decl list, D.t list)
    result =
  let open Cabol_backend.Ffi_program in
  let eff = effective_target ~cfg_target ~in_source:scan.fs_target in
  match guard_target ~language_id ~filename:path ~line:1 eff with
  | Error d -> Error [ d ]
  | Ok () ->
      let rec go acc = function
        | [] -> Ok (eff, List.rev acc)
        | (name, lib, sym, cif_s, line) :: rest -> (
            match Cabol_backend.Foreign_ffi.parse_cif cif_s with
            | Error e ->
                Error
                  [ diag ~language_id ~filename:path ~line
                      ~code:e.Cabol_backend.Foreign_ffi.code
                      (Printf.sprintf "invalid CIF for %s: %s" name
                         e.Cabol_backend.Foreign_ffi.message) ]
            | Ok cif ->
                let d =
                  { d_name = name; d_lib = lib; d_symbol = sym; d_cif = cif }
                in
                (match check_decl ~language_id ~filename:path ~line eff d with
                | Error diag -> Error [ diag ]
                | Ok () -> go (d :: acc) rest))
      in
      go [] scan.fs_decls

module U = Cabol_uplc.Uplc_ast

let eval_ffi_stmts ~path ~ctx (stmts : (string * int) list) =
  let env : (string, U.term) Hashtbl.t = Hashtbl.create 8 in
  let open Cabol_backend.Ffi_program in
  let rec expr p =
    let t = term p in
    let rec loop acc =
      fp_ws p;
      match fp_peek p with
      | Some ('+' | '-' as op) ->
          p.i <- p.i + 1;
          let r = term p in
          loop (binop op acc r)
      | _ -> acc
    in
    loop t
  and binop op a b =
    match (a, b) with
    | U.Constant (U.Integer x), U.Constant (U.Integer y) ->
        int_term
          (match op with '+' -> Z.add x y | '-' -> Z.sub x y | _ -> Z.mul x y)
    | _ ->
        U.apply_builtin
          (match op with
          | '+' -> U.AddInteger
          | '-' -> U.SubtractInteger
          | _ -> U.MultiplyInteger)
          [ a; b ]
  and term p =
    let t = factor p in
    let rec loop acc =
      fp_ws p;
      match fp_peek p with
      | Some '*' ->
          p.i <- p.i + 1;
          loop (binop '*' acc (factor p))
      | _ -> acc
    in
    loop t
  and factor p =
    fp_ws p;
    match fp_peek p with
    | Some '-' ->
        p.i <- p.i + 1;
        (match factor p with
        | U.Constant (U.Integer z) -> int_term (Z.neg z)
        | t -> U.apply_builtin U.SubtractInteger [ int_term Z.zero; t ])
    | Some '(' ->
        p.i <- p.i + 1;
        let t = expr p in
        fp_char p ')';
        t
    | Some ch when ch >= '0' && ch <= '9' -> int_term (fp_int p)
    | Some '"' -> bytes_term (fp_string p)
    | Some _ -> (
        let name = fp_name p in
        fp_ws p;
        match find_decl ctx name with
        | Some d -> (
            (match fp_peek p with
            | Some '[' ->
                p.i <- p.i + 1;
                let args = ref [] in
                let rec more () =
                  args := !args @ [ expr p ];
                  fp_ws p;
                  match fp_peek p with
                  | Some ';' -> p.i <- p.i + 1; more ()
                  | _ -> ()
                in
                (match fp_peek p with Some ']' -> () | _ -> more ());
                fp_char p ']';
                ffi_apply p d !args
            | _ ->
                let arg = factor p in
                ffi_apply p d [ arg ]))
        | None -> (
            match Hashtbl.find_opt env name with
            | Some t -> t
            | None ->
                fp_fail p
                  (Printf.sprintf "unbound name %S in foreign main" name)))
    | None -> fp_fail p "expected an expression"
  and ffi_apply p d args =
    let tys = d.d_cif.Foreign_ffi.cif_args in
    if List.length args <> List.length tys then
      fp_fail p
        (Printf.sprintf "%s expects %d argument(s), got %d" d.d_name
           (List.length tys) (List.length args));
    let data_args =
      List.map2 (fun ty a -> data_arg ty a) tys args
    in
    call ctx d data_args
  in
  let last = ref None in
  List.iter
    (fun (text, line) ->
      let p = { s = text; i = 0; line; path } in
      (* Assignment? [name: expr] (a lone trailing [2:] decl was
         already consumed by the scanner). *)
      let saved = p.i in
      let is_assign =
        try
          ignore (fp_name p);
          fp_char p ':';
          fp_peek p <> Some '2'
        with Ffi_refuse _ -> false
      in
      p.i <- saved;
      if is_assign then (
        let name = fp_name p in
        fp_char p ':';
        let v = expr p in
        fp_end p;
        Hashtbl.replace env name v;
        last := Some v)
      else
        let v = expr p in
        fp_end p;
        last := Some v)
    stmts;
  match !last with
  | Some t -> t
  | None ->
      ffi_refuse ~path ~line:1 ~code:"KARD-EFFI1"
        "foreign program has no main expression"

let try_compile_ffi ?config ~path src :
    [ `Not_ffi | `Failed of D.t list | `Outcome of Cabol_backend.Compile.compile_outcome ] =
  match scan_ffi ~path src with
  | None -> `Not_ffi
  | Some scan -> (
      let cfg =
        Option.value config
          ~default:(Cabol_backend.Backend_config.default ())
      in
      try
        match
          resolve_ffi ~path ~cfg_target:cfg.Backend_config.target scan
        with
        | Error ds -> `Failed ds
        | Ok (eff, decls) ->
            let ctx = Cabol_backend.Ffi_program.make_ctx decls in
            let body = eval_ffi_stmts ~path ~ctx scan.fs_stmts in
            let cfg =
              {
                cfg with
                Backend_config.target = eff;
                Backend_config.entry_mode = Backend_config.Main_zero;
              }
            in
            `Outcome
              (Cabol_backend.Ffi_program.finish ~config:cfg ~target:eff
                 ~language_id ctx body)
      with Ffi_refuse d -> `Failed [ d ])

let compile_source ?requested_optimization ?params_sidecar ?debug_labels
    ?config ?check_policy ?cabol_checks ~(path : string) (src : string) :
    (Cabol_backend.Compile.compile_outcome, D.t list) result =
  match try_compile_ffi ?config ~path src with
  | `Failed ds -> Error ds
  | `Outcome o -> Ok o
  | `Not_ffi ->
      let level = Option.value requested_optimization ~default:Cabol_common.Optimization_level.default in
      let share_reductions = level = Cabol_common.Optimization_level.O3 in
      (match elaborate ~share_reductions ?check_policy ~path src with
      | Error ds -> Error ds
      | Ok prog ->
          compile_program ?requested_optimization ?params_sidecar ?debug_labels
            ?config ?cabol_checks prog)

(** Parse and check without a backend run: diagnostics only. *)
let check_source ?check_policy ~(path : string) (src : string) : D.t list =
  let ffi_diags () =
    match scan_ffi ~path src with
    | None -> None
    | Some scan ->
        let cfg_target =
          (Backend_config.default ()).Backend_config.target
        in
        (try
           match resolve_ffi ~path ~cfg_target scan with
           | Error ds -> Some ds
           | Ok _ -> Some []
         with Ffi_refuse d -> Some [ d ])
  in
  match ffi_diags () with
  | Some ds -> ds
  | None -> (
      match program_of_source ?check_policy ~path src with
      | Error ds -> ds
      | Ok prog -> (
          match IR.unconditional_accept_warning prog with
          | Some w -> [ w ]
          | None -> []))
