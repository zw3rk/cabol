open OUnit2
open Cabol_cps
open Cps_ast

module O = Cabol_common.Optimization_level

(* Bounded shrink differential (default-O3 lane round 2, item 3): generate
   small well-formed CPS terms that deliberately reuse continuation and
   term names across definition/rest, inner/outer scopes, and argument
   positions; compile each through [Compile.compile_from_cps] at O3 with
   shrink enabled and with shrink disabled (dynamic [CABOL_DEBUG_CPS_DISABLE]
   gate); evaluate both on fixed inputs with the reference evaluator and
   require equal outcomes (compile success and accept/reject).

   Seeded and reproducible. [SHRINK_DIFF_SEEDS]/[SHRINK_DIFF_START] resize
   the run (suite default 200; the lane ran 5,000 in scratch).
   [SHRINK_DIFF_LOG] names a file receiving counts and every divergence.
   [SHRINK_DIFF_DUMP] names a directory receiving the first 50 valid terms'
   on/off UPLC pairs plus a manifest for pluc confirmation. *)

let seeds =
  match Sys.getenv_opt "SHRINK_DIFF_SEEDS" with
  | Some s -> (try int_of_string s with Failure _ -> 200)
  | None -> 200

let seed_start =
  match Sys.getenv_opt "SHRINK_DIFF_START" with
  | Some s -> (try int_of_string s with Failure _ -> 0)
  | None -> 0

let dump_dir = Sys.getenv_opt "SHRINK_DIFF_DUMP"
let log_path = Sys.getenv_opt "SHRINK_DIFF_LOG"

let cont_pool = [| "k"; "h" |]
let var_pool = [| "x"; "y"; "p"; "z" |]
let max_depth = 5
let dump_count = 50

(* Term variables in scope, plus continuations in scope with the arity of
   their visible binding (innermost first, so shadowing resolves). *)
type env = { vars : string list; conts : (string * int) list }

let pick_list rng l = List.nth l (Random.State.int rng (List.length l))
let pick_array rng a = a.(Random.State.int rng (Array.length a))

(* Innermost arity for a continuation name. *)
let lookup_arity env name = List.assoc name env.conts

let distinct_names env =
  List.sort_uniq String.compare (List.map fst env.conts)

let pick_cont rng env =
  let name = pick_list rng (distinct_names env) in
  (name, lookup_arity env name)

let arity1_conts env =
  List.filter_map
    (fun name -> match lookup_arity env name with 1 -> Some name | _ -> None)
    (distinct_names env)

let gen_value rng env =
  match Random.State.int rng 10 with
  | 0 -> TValue (VInt (Random.State.int rng 4))
  | 1 -> TValue (VBool (Random.State.bool rng))
  | 2 -> TValue VUnit
  | _ -> TVar (pick_list rng env.vars)

let gen_params rng =
  let n = 1 + Random.State.int rng 2 in
  let rec loop acc =
    if List.length acc >= n then acc
    else
      let v = pick_array rng var_pool in
      if List.mem v acc then loop acc else loop (v :: acc)
  in
  loop []

let rec gen_term rng depth env =
  if depth <= 0 then gen_leaf rng env
  else
    match Random.State.int rng 10 with
    | 0 ->
        let x = pick_array rng var_pool in
        TLet
          ( x,
            gen_value rng env,
            gen_term rng (depth - 1) { env with vars = x :: env.vars } )
    | 1 | 2 ->
        (* Same small name pools guarantee shadowing across scopes. The
           definition sees the outer continuation scope (nonrecursive);
           only the rest sees the new binding. Parameters scope over the
           definition only. *)
        let c = pick_array rng cont_pool in
        let params = gen_params rng in
        let defn =
          gen_term rng (depth - 1)
            { vars = params @ env.vars; conts = env.conts }
        in
        let rest =
          gen_term rng (depth - 1)
            { env with conts = (c, List.length params) :: env.conts }
        in
        TLetCont (c, params, defn, rest)
    | 3 ->
        let c, n = pick_cont rng env in
        TContApp (c, List.init n (fun _ -> gen_value rng env))
    | 4 -> (
        match arity1_conts env with
        | [] -> gen_leaf rng env
        | names ->
            let c = pick_list rng names in
            let op, args =
              if Random.State.bool rng then
                (PChooseUnit, [ gen_value rng env; gen_value rng env ])
              else (PAdd, [ gen_value rng env; gen_value rng env ])
            in
            TPrimApp (op, args, c))
    | 5 ->
        TIf
          ( gen_value rng env,
            gen_term rng (depth - 1) env,
            gen_term rng (depth - 1) env )
    | 6 ->
        (* Immediately-applied lambda value. *)
        let p = pick_array rng var_pool in
        TApp
          ( TValue (VBuiltin "lambda"),
            [ TVar p; gen_term rng (depth - 1) { env with vars = p :: env.vars } ]
          )
    | 7 ->
        (* General application with a computed function child (never a
           bare variable, so no fix-combinator loop can hang evaluation).
           The function child may itself be a jump, mirroring the F3
           probe shapes. *)
        TApp (gen_term rng (depth - 1) env, [ gen_value rng env ])
    | _ -> gen_leaf rng env

and gen_leaf rng env =
  let v = gen_value rng env in
  if env.conts = [] then
    if Random.State.bool rng then THalt v else TError "gen-leaf"
  else
    match Random.State.int rng 4 with
    | 0 -> THalt v
    | 1 -> TError "gen-leaf"
    | 2 ->
        let c, n = pick_cont rng env in
        TContApp (c, List.init n (fun _ -> gen_value rng env))
    | _ -> (
        match arity1_conts env with
        | [] -> THalt v
        | names ->
            TPrimApp (PChooseUnit, [ v; v ], pick_list rng names))

let gen_body seed =
  let rng = Random.State.make [| seed; 0x9E3779B9 |] in
  (* The wrapper binds two live identity continuations so generated uses
     always have an outer binding to resolve against (and to shadow). *)
  let env = { vars = [ "ctx" ]; conts = [ ("h", 1); ("k", 1) ] } in
  let inner = gen_term rng max_depth env in
  TLetCont
    ("k", [ "x" ], TVar "x", TLetCont ("h", [ "y" ], TVar "y", inner))

let make_input body : Cabol_backend.Backend_input.t =
  {
    program =
      { name = "shrink-diff"; params = [ "ctx" ]; body; var_encodings = [] };
    source_files = [];
    field_strategy = Cabol_backend.Backend_input.No_fields;
    language_id = "cabol";
    language_version = "0.0.0";
    purpose = None;
    source_map_locs = None;
  }

let config : Cabol_backend.Backend_config.t =
  {
    (Cabol_backend.Backend_config.default ()) with
    optimization = O.O3;
    pretty = true;
    emit_source_map = false;
    deterministic_seed = "shrink-diff";
  }

let fixed_inputs =
  [ Cabol_uplc.Uplc_ast.Unit; Bool true; Integer (Z.of_int 3) ]

type side =
  | Compiled of string list
  | NoArtifact of string
  | Exn of string

let side_tag = function
  | Compiled _ -> "compiled"
  | NoArtifact _ -> "no-artifact"
  | Exn _ -> "exn"

(* Full per-body result: the compared outcome plus the compiled UPLC
   text when compilation succeeded (used for the pluc sample dump). *)
let compile_full body =
  let outcome =
    try
      let result =
        Cabol_backend.Compile.compile_from_cps config (make_input body)
      in
      match result.Cabol_backend.Compile.artifacts with
      | Some arts -> `Ok arts
      | None ->
          `NoArtifact
            (String.concat "; "
               (List.map Cabol_backend.Diagnostic.to_string result.diagnostics))
    with exn -> `Exn (Printexc.to_string exn)
  in
  match outcome with
  | `NoArtifact diagnostics -> (NoArtifact diagnostics, None)
  | `Exn msg -> (Exn msg, None)
  | `Ok arts ->
      let program = arts.Cabol_backend.Backend_artifacts.uplc_program in
      let evals =
        List.map
          (fun arg ->
            Cabol_backend.Eval_reference.string_of_outcome
              (Cabol_backend.Eval_reference.run_applied program [ arg ]))
          fixed_inputs
      in
      ( Compiled evals,
        Some arts.Cabol_backend.Backend_artifacts.uplc_text )

(* The shrink-disabled side runs in a forked child (one fork per test):
   the child sets [CABOL_DEBUG_CPS_DISABLE=shrink] in its own environment
   and marshals its results back, so this process's environment — which
   OUnit requires to stay unchanged — is never touched. The debug gate
   reads the environment dynamically, so the child observes the setting. *)
let compile_off_sides bodies =
  let rd, wr = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      Unix.close rd;
      Unix.putenv "CABOL_DEBUG_CPS_DISABLE" "shrink";
      let channel = Unix.out_channel_of_descr wr in
      (try Marshal.to_channel channel (List.map compile_full bodies) [] with _ -> ());
      close_out channel;
      Unix._exit 0
  | pid ->
      Unix.close wr;
      let channel = Unix.in_channel_of_descr rd in
      let outcomes : (side * string option) list = Marshal.from_channel channel in
      close_in channel;
      let _, _ = Unix.waitpid [] pid in
      outcomes
  | exception _ -> List.map (fun _ -> (Exn "fork failed", None)) bodies

let write_file dir name text =
  let channel = open_out (Filename.concat dir name) in
  output_string channel text;
  close_out channel

let test_shrink_differential _ =
  let log_lines = ref [] in
  let emit line = log_lines := line :: !log_lines in
  let valid = ref 0 in
  let skipped = ref 0 in
  let agreed = ref 0 in
  let divergences = ref [] in
  let dumped = ref 0 in
  let shrink_fired = ref 0 in
  let artifacts_differ = ref 0 in
  let hist_ok = ref 0 in
  let hist_noart = ref 0 in
  let hist_exn = ref 0 in
  let hist_accept = ref 0 in
  let hist_reject = ref 0 in
  (match dump_dir with
  | Some dir -> (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ())
  | None -> ());
  let valid_bodies = ref [] in
  for i = 0 to seeds - 1 do
    let seed = seed_start + i in
    let body = gen_body seed in
    let prog =
      { name = "shrink-diff"; params = [ "ctx" ]; body; var_encodings = [] }
    in
    if (Cabol_cps.Cps_validator.validate_program prog).errors <> [] then (
      incr skipped;
      emit (Printf.sprintf "seed %d: SKIP (ill-formed)" seed))
    else (
      incr valid;
      valid_bodies := (seed, body) :: !valid_bodies)
  done;
  let valid_bodies = List.rev !valid_bodies in
  List.iter
    (fun (_, body) ->
      if not (Cabol_cps.Cps_ast.semantic_equal body (Cabol_cps.Optimize.shrink_fixpoint body)) then
        incr shrink_fired)
    valid_bodies;
  let off_full = compile_off_sides (List.map snd valid_bodies) in
  List.iter2
    (fun (seed, body) (off_side, off_text) ->
      let on_side, on_text = compile_full body in
      (match (on_text, off_text) with
      | Some a, Some b -> if a <> b then incr artifacts_differ
      | _ -> ());
      (match on_side with
      | Compiled evals ->
          incr hist_ok;
          List.iter
            (fun e ->
              if String.length e >= 7 && String.sub e 0 7 = "Success" then incr hist_accept
              else incr hist_reject)
            evals
      | NoArtifact _ -> incr hist_noart
      | Exn _ -> incr hist_exn);
      let agree =
        side_tag on_side = side_tag off_side
        &&
        match (on_side, off_side) with
        | Compiled a, Compiled b -> a = b
        | NoArtifact _, NoArtifact _ -> true
        | Exn a, Exn b -> a = b
        | _ -> false
      in
      (match (dump_dir, on_side, off_side, on_text, off_text) with
      | Some dir, Compiled on_evals, Compiled off_evals, Some on_uplc, Some off_uplc
        when !dumped < dump_count ->
          write_file dir (Printf.sprintf "%d.on.uplc" seed) on_uplc;
          write_file dir (Printf.sprintf "%d.off.uplc" seed) off_uplc;
          let quote s = Printf.sprintf "%S" s in
          emit
            (Printf.sprintf "manifest %d on=[%s] off=[%s]" seed
               (String.concat ";" (List.map quote on_evals))
               (String.concat ";" (List.map quote off_evals)));
          incr dumped
      | _ -> ());
      if agree then incr agreed
      else (
        divergences := seed :: !divergences;
        let show = function
          | Compiled evals -> "compiled [" ^ String.concat " | " evals ^ "]"
          | NoArtifact diagnostics -> "no-artifact (" ^ diagnostics ^ ")"
          | Exn msg -> "exn (" ^ msg ^ ")"
        in
        emit
          (Printf.sprintf "seed %d: DIVERGE on=%s off=%s" seed (show on_side)
             (show off_side));
        emit
          (Printf.sprintf "seed %d term: %s" seed
             (Cabol_cps.Cps_pp.term_to_string body))))
    valid_bodies off_full;
  let summary =
    Printf.sprintf
      "seeds=%d start=%d valid=%d skipped=%d agreed=%d divergences=%d dumped=%d shrink_fired=%d artifacts_differ=%d ok=%d noart=%d exn=%d accept_evals=%d reject_evals=%d"
      seeds seed_start !valid !skipped !agreed (List.length !divergences) !dumped
      !shrink_fired !artifacts_differ !hist_ok !hist_noart !hist_exn !hist_accept
      !hist_reject
  in
  emit summary;
  (match log_path with
  | Some path ->
      let channel = open_out path in
      List.iter
        (fun line -> output_string channel (line ^ "\n"))
        (List.rev !log_lines);
      close_out channel
  | None -> ());
  print_string (summary ^ "\n");
  flush stdout;
  assert_bool
    ("no ill-formed terms expected, skipped=" ^ string_of_int !skipped)
    (!skipped = 0);
  assert_bool
    (Printf.sprintf "shrink divergences at seeds: %s"
       (String.concat "," (List.map string_of_int (List.rev !divergences))))
    (!divergences = [])

let suite =
  "shrink differential" >::: [ "O3 shrink on/off agrees on generated terms" >:: test_shrink_differential ]

let () = run_test_tt_main suite
