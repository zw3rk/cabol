(** Steppable CEK debugger engine for [cabol-dap] (see [.mli]).

    The machine mirrors the legacy (strict) [Eval_reference.eval]
    transition-for-transition (strict application including
    [ifThenElse] branch arguments, PV11 [Case] selection including
    pair/list/constr component application) with an explicit
    continuation stack, so
    breakpoints, stepping, lexical inspection and per-step ExBudget
    deltas are all observable between transitions. *)

module U = Cabol_uplc.Uplc_ast
module ER = Cabol_backend.Eval_reference
module CM = Cabol_backend.Plutus_v3_cost_model
module DC = Dap_compile

type loc = { file : string; line : int; column : int }

type frame_info = {
  name : string;
  loc : loc option;
  env : ER.env;
  is_top : bool;
}

type cont =
  | CCall of frame_info (** Marker under a closure/delay body; records depth. *)
  | CApplyFun of U.term * ER.env (** Evaluating function; then evaluate arg. *)
  | CApplyArg of ER.value (** Evaluating arg; then apply function value. *)
  | CForce
  | CConstrFields of int * U.term list * ER.value list * ER.env
  | CCase of U.term list * ER.env
  | CCaseApply1 of ER.value * ER.value (* first, second component values *)
  | CCaseApply2 of ER.value (* second component value *)
  | CApplySeq of ER.value list (** Constr case: remaining field values. *)

type state =
  | Enter of U.term * ER.env
  | ReturnV of ER.value
  | Done of ER.t
  | Failed of string

type budget = {
  cpu : Int64.t;
  mem : Int64.t;
  delta_cpu : Int64.t;
  delta_mem : Int64.t;
  steps : int;
  last_kind : string;
}

type outcome = Stopped of string | Finished of ER.t

type t = {
  compiled : DC.compiled;
  frontend : string;
  mutable state : state;
  mutable cont : cont list;
  mutable cur_loc : loc option;
  mutable cur_env : ER.env;
  mutable cur_kind : string;
  mutable cpu : Int64.t;
  mutable mem : Int64.t;
  mutable win_cpu : Int64.t;
  mutable win_mem : Int64.t;
  mutable steps : int;
  mutable breakpoints : (string * int) list;
      (** (file as requested, resolved line) *)
  mutable no_debug : bool;
      (** R2: [noDebug] launch — breakpoints never stop execution. *)
  mutable last_outcome : ER.t option;
}

let max_micro_steps = 20_000_000
let max_charged_steps = 100_000_000

(* Exact Plutus V3 CEK pricing (see [Plutus_v3_cost_model]): each
   entered node charges its cek step (16_000 CPU / 100 mem; the
   [Error] node charges 0), and a saturated builtin charges its
   pinned builtin cost on top of the [Builtin] node's own step.
   Saturation is not a CEK transition, so it does not count in
   [steps]; it does set [last_kind] to ["builtin"]. All budget
   arithmetic is saturating [Int64] (32-bit-safe under js_of_ocaml). *)
let cek_step_of_kind = function
  | ER.KVar -> CM.Var
  | ER.KConst -> CM.Const
  | ER.KLam -> CM.Lam
  | ER.KDelay -> CM.Delay
  | ER.KForce -> CM.Force
  | ER.KApply -> CM.Apply
  | ER.KBuiltin -> CM.Builtin
  | ER.KCase -> CM.Case
  | ER.KConstr -> CM.Constr
  | ER.KError -> CM.Error

let add_cost t (c : CM.cost) =
  t.cpu <- CM.sat_add t.cpu c.cpu;
  t.mem <- CM.sat_add t.mem c.mem;
  t.win_cpu <- CM.sat_add t.win_cpu c.cpu;
  t.win_mem <- CM.sat_add t.win_mem c.mem

let charge t kind =
  add_cost t (CM.cek_cost (cek_step_of_kind kind));
  t.steps <- t.steps + 1;
  t.cur_kind <- ER.step_name kind;
  if t.steps > max_charged_steps then failwith "step budget exhausted"

let charge_builtin t b args =
  add_cost t (CM.builtin_cost b args);
  t.cur_kind <- "builtin"

let loc_of_ast frontend (l : Cabol_common.Ast.loc) : loc =
  let col =
    match frontend with
    | "pascard" | "adabasic" -> max 1 l.Cabol_common.Ast.col_start
    | _ -> l.Cabol_common.Ast.col_start + 1
  in
  { file = l.Cabol_common.Ast.filename; line = l.Cabol_common.Ast.line_start; column = col }

let create (compiled : DC.compiled) ~arg =
  let initial =
    U.Apply (compiled.DC.program.U.term, U.Constant arg)
  in
  let t =
    {
      compiled;
      frontend = compiled.DC.language_id;
      state = Enter (initial, ER.empty_env);
      cont = [];
      cur_loc = None;
      cur_env = ER.empty_env;
      cur_kind = "startup";
      cpu = CM.startup_cost.cpu;
      mem = CM.startup_cost.mem;
      win_cpu = 0L;
      win_mem = 0L;
      steps = 0;
      breakpoints = [];
      no_debug = false;
      last_outcome = None;
    }
  in
  t

let is_finished t =
  match t.state with Done _ | Failed _ -> true | _ -> false

let finished_outcome t =
  match t.state, t.last_outcome with
  | Done o, _ -> o
  | Failed msg, _ -> ER.Failure msg
  | _ -> ER.Failure "not finished"

(* ── Value application (mirrors Eval_reference.apply_value) ─────────── *)

let apply_value t fv xv =
  match fv with
  | ER.VClosure (env', name, body) ->
      let fname =
        match name with U.Name (s, _) -> s | U.DeBruijn _ -> "<lambda>"
      in
      let fenv = ER.extend_env env' name xv in
      t.cont <-
        CCall { name = fname; loc = t.cur_loc; env = fenv; is_top = false }
        :: t.cont;
      t.state <- Enter (body, fenv)
  | ER.VBuiltin (b, acc, fc) -> (
      let needed = Cabol_uplc.Codegen_textual.builtin_force_count b in
      if fc < needed then
        t.state <-
          Failed
            (Printf.sprintf
               "Cannot apply polymorphic builtin %s: expects %d force(s) \
                before arguments (got %d)"
               (U.string_of_builtin b) needed fc)
      else
      let acc' = acc @ [ xv ] in
      if List.length acc' < ER.builtin_arity b then
        t.state <- ReturnV (ER.VBuiltin (b, acc', fc))
      else if List.length acc' = ER.builtin_arity b then begin
        if U.is_ffi_builtin b then
          t.state <-
            Failed
              (Printf.sprintf
                 "FFI-E4001: uplcrane builtin %s requires the native \
                  uplcrane runtime; the debugger refuses it"
                 (U.string_of_builtin b))
        else begin
        charge_builtin t b acc';
        match ER.saturate_builtin b acc' with
        | ER.Success v ->
            (* Strict, like the legacy reference evaluator and the
               CEK: branch arguments were evaluated before saturation
               (compiled code delay-wraps them; a surrounding Force
               then enters the chosen delay). *)
            t.state <- ReturnV v
        | ER.Failure msg -> t.state <- Failed msg
        | ER.Unsupported msg -> t.state <- Failed msg
        end
      end
      else t.state <- Failed "builtin: over-applied")
  | ER.VConst _ | ER.VValue _ | ER.VBlsG1 _ | ER.VBlsG2 _ | ER.VBlsMl _ ->
      t.state <- Failed "applied non-function (constant)"
  | ER.VDelay _ -> t.state <- Failed "applied non-function (delay)"
  | ER.VConstr _ -> t.state <- Failed "applied non-function (constr)"

let is_function_value = function
  | ER.VClosure _ | ER.VBuiltin _ -> true
  | _ -> false

let name_string = function U.Name (s, _) -> s | U.DeBruijn i -> Printf.sprintf "$%d" i

(* ── One micro-transition ────────────────────────────────────────────── *)

let step_enter t term env =
  t.cur_env <- env;
  match term with
  | U.TLocated (l, body) ->
      t.cur_loc <- Some (loc_of_ast t.frontend l);
      t.state <- Enter (body, env)
  | U.Constant c ->
      charge t ER.KConst;
      t.state <- ReturnV (ER.VConst c)
  | U.Lambda (n, body) ->
      charge t ER.KLam;
      t.state <- ReturnV (ER.VClosure (env, n, body))
  | U.Var n -> (
      charge t ER.KVar;
      match ER.lookup_value env n with
      | Some v -> t.state <- ReturnV v
      | None -> t.state <- Failed (Printf.sprintf "unbound name %s" (name_string n)))
  | U.Builtin b ->
      charge t ER.KBuiltin;
      t.state <- ReturnV (ER.VBuiltin (b, [], 0))
  | U.Delay body ->
      charge t ER.KDelay;
      t.state <- ReturnV (ER.VDelay (env, body))
  | U.Error ->
      charge t ER.KError;
      t.state <- Failed "error term"
  | U.Apply (f, x) ->
      charge t ER.KApply;
      t.cont <- CApplyFun (x, env) :: t.cont;
      t.state <- Enter (f, env)
  | U.Force body ->
      charge t ER.KForce;
      t.cont <- CForce :: t.cont;
      t.state <- Enter (body, env)
  | U.Constr (tag, fields) ->
      charge t ER.KConstr;
      if tag < 0 then
        t.state <- Failed (Printf.sprintf "constr: negative tag %d" tag)
      else (
        match fields with
        | [] -> t.state <- ReturnV (ER.VConstr (tag, []))
        | first :: rest ->
            t.cont <- CConstrFields (tag, rest, [], env) :: t.cont;
            t.state <- Enter (first, env))
  | U.Case (scrutinee, branches) ->
      charge t ER.KCase;
      t.cont <- CCase (branches, env) :: t.cont;
      t.state <- Enter (scrutinee, env)

let apply2 t env branch c1 c2 =
  t.cont <- CCaseApply1 (ER.VConst c1, ER.VConst c2) :: t.cont;
  t.state <- Enter (branch, env)

let step_case t branches env v =
  let n = List.length branches in
  let fail msg = t.state <- Failed msg in
  match v with
  | ER.VConst (U.Bool b) ->
      if (not b && (n = 1 || n = 2)) || (b && n = 2) then
        t.state <- Enter (List.nth branches (if b then 1 else 0), env)
      else
        fail
          (Printf.sprintf "case: Bool %s needs %s, got %d"
             (if b then "True" else "False")
             (if b then "exactly 2 branches" else "1 or 2 branches")
             n)
  | ER.VConst (U.Integer z) ->
      if Z.sign z >= 0 && Z.fits_int z then
        let i = Z.to_int z in
        if i < n then t.state <- Enter (List.nth branches i, env)
        else fail (Printf.sprintf "case: Integer index %d out of %d" i n)
      else fail "case: Integer index out of bounds"
  | ER.VConst U.Unit -> (
      match branches with
      | [ branch ] -> t.state <- Enter (branch, env)
      | _ ->
          fail
            (Printf.sprintf "case: Unit needs exactly 1 branch, got %d" n))
  | ER.VConst (U.Pair (_, _, first, second)) -> (
      match branches with
      | [ branch ] -> apply2 t env branch first second
      | _ ->
          fail
            (Printf.sprintf "case: Pair needs exactly 1 branch, got %d" n))
  | ER.VConst (U.List (ty, items)) -> (
      match (items, branches) with
      | [], [ _ ] -> fail "case: empty list with 1 branch"
      | [], [ _; empty_branch ] -> t.state <- Enter (empty_branch, env)
      | head :: tail, ([ cons_branch ] | [ cons_branch; _ ]) ->
          apply2 t env cons_branch head (U.List (ty, tail))
      | _, _ ->
          fail
            (Printf.sprintf "case: List needs 1 or 2 branches, got %d" n))
  | ER.VConstr (tag, field_values) ->
      if tag >= 0 && tag < n then begin
        t.cont <- CApplySeq field_values :: t.cont;
        t.state <- Enter (List.nth branches tag, env)
      end
      else
        fail
          (Printf.sprintf "case: Constr tag %d out of %d branches" tag n)
  | _ ->
      fail
        "case: scrutinee must be a Bool, Integer, Unit, Pair, List \
         constant or Constr value"

let step_return t v =
  match t.cont with
  | [] -> t.state <- Done (ER.Success v)
  | frame :: rest ->
      t.cont <- rest;
      match frame with
      | CCall _ -> t.state <- ReturnV v
      | CApplyFun (x, env) ->
          if is_function_value v then begin
            t.cont <- CApplyArg v :: t.cont;
            t.state <- Enter (x, env)
          end
          else begin
            match v with
            | ER.VConst _ | ER.VValue _ | ER.VBlsG1 _ | ER.VBlsG2 _
            | ER.VBlsMl _ ->
                t.state <- Failed "applied non-function (constant)"
            | ER.VDelay _ ->
                t.state <- Failed "applied non-function (delay)"
            | ER.VConstr _ ->
                t.state <- Failed "applied non-function (constr)"
            | ER.VClosure _ | ER.VBuiltin _ ->
                t.state <- Failed "applied non-function"
          end
      | CApplyArg fv -> apply_value t fv v
      | CCaseApply1 (first, second) ->
          t.cont <- CCaseApply2 second :: t.cont;
          apply_value t v first
      | CCaseApply2 second -> apply_value t v second
      | CApplySeq fields -> (
          match fields with
          | [] -> t.state <- ReturnV v
          | xv :: rest_fields ->
              t.cont <- CApplySeq rest_fields :: t.cont;
              apply_value t v xv)
      | CForce -> (
          match v with
          | ER.VDelay (env', body) ->
              t.cont <-
                CCall
                  {
                    name = "<delay>";
                    loc = t.cur_loc;
                    env = env';
                    is_top = false;
                  }
                :: t.cont;
              t.state <- Enter (body, env')
          | ER.VBuiltin (b, acc, fc) ->
              let mx = Cabol_uplc.Codegen_textual.builtin_force_count b in
              if fc + 1 <= mx then
                t.state <- ReturnV (ER.VBuiltin (b, acc, fc + 1))
              else if mx = 0 then
                t.state <-
                  Failed
                    (Printf.sprintf "Cannot force non-polymorphic builtin %s"
                       (U.string_of_builtin b))
              else
                t.state <-
                  Failed
                    (Printf.sprintf
                       "Too many forces on polymorphic builtin (max %d)" mx)
          | ER.VConst _ | ER.VValue _ | ER.VBlsG1 _ | ER.VBlsG2 _
          | ER.VBlsMl _ ->
              t.state <- Failed "Cannot force constant value"
          | ER.VConstr _ -> t.state <- Failed "Cannot force constr value"
          | ER.VClosure _ -> t.state <- Failed "Cannot force lambda value")
      | CConstrFields (tag, rest_fields, acc_rev, env) -> (
          let acc_rev' = v :: acc_rev in
          match rest_fields with
          | [] -> t.state <- ReturnV (ER.VConstr (tag, List.rev acc_rev'))
          | first :: rest' ->
              t.cont <- CConstrFields (tag, rest', acc_rev', env) :: t.cont;
              t.state <- Enter (first, env))
      | CCase (branches, env) -> step_case t branches env v

let step_once t =
  match t.state with
  | Enter (term, env) -> step_enter t term env
  | ReturnV v -> step_return t v
  | Done _ | Failed _ -> ()

(* ── Depth, frames, breakpoints ─────────────────────────────────────── *)

let call_frames t =
  List.filter (fun c -> match c with CCall _ -> true | _ -> false) t.cont

let depth t = List.length (call_frames t)

let current_loc t = t.cur_loc

(* R2 DAP: exact normalized matching lives in [Dap_compile] (shared
    with breakpoint resolution); no basename fallback. *)
let normalize_path = DC.normalize_path
let file_matches a b = DC.file_matches a b

let set_no_debug t v = t.no_debug <- v

let breakpoint_hit t =
  if t.no_debug then false
  else
    match t.cur_loc with
    | None -> false
    | Some l ->
        List.exists
          (fun (f, line) -> file_matches f l.file && line = l.line)
          t.breakpoints

let set_breakpoints t ~file lines =
  t.breakpoints <-
    List.filter (fun (f, _) -> not (file_matches f file)) t.breakpoints;
  let resolved =
    List.map
      (fun line ->
        let r = DC.resolve_breakpoint t.compiled ~file ~line in
        (match r with
        | Some rl -> t.breakpoints <- (file, rl) :: t.breakpoints
        | None -> ());
        (line, r))
      lines
  in
  resolved

(* ── Run loops ───────────────────────────────────────────────────────── *)

let finish_if_terminal t =
  match t.state with
  | Done o ->
      t.last_outcome <- Some o;
      Some (Finished o)
  | Failed msg ->
      let o = ER.Failure msg in
      t.last_outcome <- Some o;
      Some (Finished o)
  | _ -> None

let run_until t ~reason stop_pred =
  t.win_cpu <- 0L;
  t.win_mem <- 0L;
  match finish_if_terminal t with
  | Some o -> o
  | None ->
      let progressed = ref false in
      let counter = ref 0 in
      let result = ref None in
      (try
         while !result = None && not (is_finished t) do
           if !progressed && stop_pred t then result := Some (Stopped reason)
           else begin
             incr counter;
             if !counter > max_micro_steps then
               t.state <- Failed "step budget exhausted"
             else begin
               (try step_once t
                with Failure msg -> t.state <- Failed msg);
               progressed := true
             end
           end
         done
       with Failure msg -> t.state <- Failed msg);
      (match !result with
      | Some o -> o
      | None -> Finished (finished_outcome t))

let run_to_entry t =
  run_until t ~reason:"entry" (fun t -> t.cur_loc <> None)

(* A breakpoint hit only counts once execution has left the resume
   location, so continuing/stepping from a breakpoint stop at that
   line does not immediately re-trigger it; re-entering the line
   (loops) hits again. *)
let bp_hit_since_leave t entry_loc seen_diff =
  if t.cur_loc <> entry_loc then seen_diff := true;
  !seen_diff && breakpoint_hit t

let continue_run t =
  let entry_loc = t.cur_loc in
  let seen_diff = ref false in
  run_until t ~reason:"breakpoint" (fun t ->
      bp_hit_since_leave t entry_loc seen_diff)

let step_in t =
  let entry_loc = t.cur_loc in
  let entry_steps = t.steps in
  let seen_diff = ref false in
  run_until t ~reason:"step" (fun t ->
      bp_hit_since_leave t entry_loc seen_diff
      || (t.steps > entry_steps && t.cur_loc <> None && t.cur_loc <> entry_loc))

let step_over t =
  let entry_loc = t.cur_loc in
  let entry_depth = depth t in
  let entry_steps = t.steps in
  let seen_diff = ref false in
  run_until t ~reason:"step" (fun t ->
      bp_hit_since_leave t entry_loc seen_diff
      || (t.steps > entry_steps && t.cur_loc <> None
          && t.cur_loc <> entry_loc && depth t <= entry_depth))

let step_out t =
  let entry_loc = t.cur_loc in
  let entry_depth = depth t in
  let entry_steps = t.steps in
  let seen_diff = ref false in
  (* R2: stop on the return transition itself — the first step where
     frame depth drops below entry depth — WITHOUT requiring a
     location change. When caller and callee share a source
     location, the old [cur_loc <> entry_loc] conjunct kept running
     past the return (overshoot). Breakpoints still use the
     leave-then-hit discipline above. *)
  run_until t ~reason:"step" (fun t ->
      bp_hit_since_leave t entry_loc seen_diff
      || (t.steps > entry_steps && t.cur_loc <> None
          && depth t < entry_depth))

let budget t =
  {
    cpu = t.cpu;
    mem = t.mem;
    delta_cpu = t.win_cpu;
    delta_mem = t.win_mem;
    steps = t.steps;
    last_kind = t.cur_kind;
  }

(* ── Frames and locals ───────────────────────────────────────────────── *)

type frame = {
  frame_id : int;
  frame_name : string;
  frame_loc : loc option;
  frame_env : ER.env;
}

let frames t =
  let call_infos =
    List.filter_map
      (function CCall info -> Some info | _ -> None)
      t.cont
  in
  let top_name =
    match call_infos with
    | first :: _ -> first.name
    | [] -> "<top>"
  in
  let top =
    { frame_id = 1; frame_name = top_name; frame_loc = t.cur_loc; frame_env = t.cur_env }
  in
  (* R2 DAP: the innermost [CCall] IS the top frame (same call,
     current [cur_loc]); listing it again duplicated the first
     stackTrace frame. Callers are the remaining [CCall] infos. *)
  let rest =
    List.mapi
      (fun i info ->
        {
          frame_id = i + 2;
          frame_name = info.name;
          frame_loc = (match info.loc with Some _ -> info.loc | None -> t.cur_loc);
          frame_env = info.env;
        })
      (match call_infos with _ :: tl -> tl | [] -> [])
  in
  top :: rest

let locals_of_frame (f : frame) =
  let named = ER.named_bindings f.frame_env in
  let stack =
    ER.stack_values f.frame_env
    |> List.mapi (fun i v -> (Printf.sprintf "$arg%d" i, v))
  in
  named @ stack

(* ── Value formatting ────────────────────────────────────────────────── *)

let hex_of_bytes bs =
  let buf = Buffer.create (Bytes.length bs * 2) in
  Bytes.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) bs;
  Buffer.contents buf

let rec format_data (d : U.data) =
  match d with
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat "; " (List.map format_data fields))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat "; "
           (List.map
              (fun (k, v) -> Printf.sprintf "(%s, %s)" (format_data k) (format_data v))
              pairs))
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat "; " (List.map format_data ds))
  | U.I z -> Printf.sprintf "I %s" (Z.to_string z)
  | U.B bs -> Printf.sprintf "B %s" (hex_of_bytes bs)

let rec format_const = function
  | U.Integer z -> Z.to_string z
  | U.ByteString bs -> Printf.sprintf "0x%s" (hex_of_bytes bs)
  | U.String s -> Printf.sprintf "%S" s
  | U.Unit -> "unit"
  | U.Bool b -> string_of_bool b
  | U.Data d -> format_data d
  | U.List (_, xs) ->
      Printf.sprintf "[%s]" (String.concat "; " (List.map format_const xs))
  | U.Pair (_, _, a, b) ->
      Printf.sprintf "(%s, %s)" (format_const a) (format_const b)

let rec format_value = function
  | ER.VConst c -> format_const c
  | ER.VValue policies ->
      let pp_policy (pid, assets) =
        Printf.sprintf "%s: [%s]" (hex_of_bytes pid)
          (String.concat "; "
             (List.map
                (fun (name, qty) ->
                  Printf.sprintf "%s=%s" (hex_of_bytes name) (Z.to_string qty))
                assets))
      in
      Printf.sprintf "Value [%s]"
        (String.concat "; " (List.map pp_policy policies))
  | ER.VClosure (_, name, _) ->
      Printf.sprintf "<closure %s>" (name_string name)
  | ER.VBuiltin (b, args, _) ->
      Printf.sprintf "<builtin %s/%d>" (U.string_of_builtin b) (List.length args)
  | ER.VDelay _ -> "<delay>"
  | ER.VConstr (tag, fields) ->
      Printf.sprintf "constr %d [%s]" tag
        (String.concat "; " (List.map format_value fields))
  | ER.VBlsG1 _ -> "<bls12_381_G1_element>"
  | ER.VBlsG2 _ -> "<bls12_381_G2_element>"
  | ER.VBlsMl _ -> "<bls12_381_MlResult>"

let evaluate t ~frame_id expr =
  let b = budget t in
  let frame =
    List.find_opt (fun (f : frame) -> f.frame_id = frame_id) (frames t)
  in
  let env =
    match frame with Some f -> f.frame_env | None -> t.cur_env
  in
  match expr with
  | "$cpu" -> Ok (Int64.to_string b.cpu)
  | "$mem" -> Ok (Int64.to_string b.mem)
  | "$delta_cpu" -> Ok (Int64.to_string b.delta_cpu)
  | "$delta_mem" -> Ok (Int64.to_string b.delta_mem)
  | "$step" -> Ok (string_of_int b.steps)
  | "$kind" -> Ok b.last_kind
  | _ -> (
      let found =
        List.find_opt (fun (n, _) -> String.equal n expr) (locals_of_frame
          {
            frame_id;
            frame_name = "";
            frame_loc = t.cur_loc;
            frame_env = env;
          })
      in
      match found with
      | Some (_, v) -> Ok (format_value v)
      | None -> Error (Printf.sprintf "no such variable %S" expr))
