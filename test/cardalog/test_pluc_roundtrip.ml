(** Lane 91 r9b — R2-B2: every tracked CardaLog source's artifact at
    default and -O1 loads in the pinned evaluator.

    Sub-O2 levels run no depth compression, so a long goal chain (a
    deployed clause spine, the FC05 fold spine) can exceed pluc's 1024
    AST-level nesting limit while its O2/O3 twin compresses below it;
    and the text printer used to spell Data constructors lowercase,
    which pluc rejects. The backend now guards nesting depth
    ([Cabol_uplc.Optimize.ensure_encodable_depth]) and spells Data
    constructors uppercase.

    This suite pins the guarantee at three strengths:
    - the depth arithmetic and the guard's no-op on shallow terms;
    - the two repro programs (CU-214, the FC05 locked dispatch
      fixture): their default and -O1 texts load in pinned pluc and
      their verdicts agree across levels on fixed contexts;
    - the family-wide sweep: every tracked [*.clog] (minus the
      out-of-lane locked_fc01 fixtures) compiles through the public
      route at default and -O1, and every produced artifact text loads
      in pinned pluc. Refusals are fine (no artifact); anything that
      compiles but does not load fails loudly with the file list. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module Tooling = Cabol_cardalog.Cardalog_tooling
module Pluc = Cabol_backend.Pluc_process
module F = Cabol_kernel.Sc_fixture

(* The only evaluator (common rules): pinned store path, not PATH. *)
let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

(* Fixed spending context (no signatories, so the guarded legs reject);
    mirrors test_locked_params' spending_ctx. *)
let spending_ctx_data () =
  F.to_script_context_data ~signatories:[] ~validity_lower:0
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "cust";
       })

(** Load [uplc_text] in the pinned pluc ([--echo --output-format
    flat]): exit 0 with nonempty stdout proves the text parses and
    encodes. Returns the flat bytes for evaluation, or the failure
    text (result-based so the sweep can collect every failure). *)
let pluc_try_load ~label uplc_text =
  if not (Sys.file_exists pluc_bin) then
    Error (label ^ ": pinned pluc is required")
  else
    match
      Pluc.with_temp_files ~prefix:"clog_roundtrip_" (fun input _output ->
          match Pluc.try_write_text input uplc_text with
          | Error message -> Error message
          | Ok () -> (
              match
                Pluc.run_contained ~program:pluc_bin
                  ~argv:[| pluc_bin; "--echo"; "--output-format"; "flat"; input |]
                  ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                  ~stdin:Pluc.Dev_null_stdin ~wall_seconds:120.0
                  ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                  ~output_bytes:Pluc.max_output_bytes
              with
              | Error failure -> Error (Pluc.contained_failure_message failure)
              | Ok result -> Ok result))
    with
    | Error message -> Error (label ^ ": " ^ message)
    | Ok result ->
        if result.Pluc.status = Pluc.Exited 0 && Bytes.length result.Pluc.stdout > 0
        then Ok result.Pluc.stdout
        else Error (label ^ ": pluc refused the artifact text")

let pluc_load ~label uplc_text =
  match pluc_try_load ~label uplc_text with
  | Ok flat -> flat
  | Error message -> assert_failure message

(** Evaluate flat bytes against [ctx_data] (a [Pluc.data_constant]
    rendering of the context data); returns the verdict class:
    [`Accept] or [`Reject]. *)
let pluc_eval_verdict ~label flat ctx_data =
  match
    Pluc.with_temp_files ~prefix:"clog_roundeval_" (fun input _output ->
        match Pluc.try_write_text input (Bytes.to_string flat) with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:pluc_bin
                ~argv:
                  [|
                    pluc_bin;
                    "--input-format";
                    "flat";
                    "--arg";
                    ctx_data;
                    input;
                  |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:120.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result ->
      let output = Bytes.to_string result.Pluc.stdout in
      let contains sub =
        let n = String.length sub and m = String.length output in
        let rec go i =
          i + n <= m && (String.sub output i n = sub || go (i + 1))
        in
        n = 0 || go 0
      in
      if result.Pluc.status = Pluc.Exited 0 && contains "(con unit ())" then
        `Accept
      else `Reject

(** Compile through the public route (the same
    [compile_bounded_auth_structured_with] entry the CLI [-o] flag
    uses). Returns [None] for refused sources (no artifact); the
    sweep skips those. *)
let compile ?sidecar_json ~level rel =
  let path = Filename.concat project_root rel in
  let level_opt =
    match level with
    | `O3 -> Some Cabol_common.Optimization_level.O3
    | `O1 -> Some Cabol_common.Optimization_level.O1
  in
  let sidecar_file =
    match sidecar_json with
    | None -> None
    | Some json ->
        let sidecar_path = Filename.temp_file "clog_roundtrip_params_" ".json" in
        let oc = open_out_bin sidecar_path in
        Fun.protect
          ~finally:(fun () -> close_out_noerr oc)
          (fun () -> output_string oc json);
        Some sidecar_path
  in
  Fun.protect
    ~finally:(fun () ->
      match sidecar_file with
      | None -> ()
      | Some sidecar_path -> (try Sys.remove sidecar_path with Sys_error _ -> ()))
    (fun () ->
      match
        Tooling.compile_bounded_auth_structured_with
          ~requested_optimization:level_opt ~params_sidecar:sidecar_file
          ~input_file:path
      with
      | Error _ -> None
      | Ok artifact -> Some artifact.Tooling.uplc_text)

(* The two R2-B2 repros, relative to the project root. *)
let cu214 =
  "examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog"

let fc05_fixture = "test/cardalog/fixtures/fc05_locked_dispatch.clog"

let test_depth_limit _ =
  assert_equal 1024 Opt.max_encodable_program_depth
    ~msg:"pluc nesting limit (calibrated: 1022 nested lams parse, 1023 do not)"

let rec nested_lams n body =
  if n <= 0 then body
  else nested_lams (n - 1) (U.Lambda (U.Name ("x", 0), body))

let test_depth_arithmetic _ =
  let leaf = U.Constant U.Unit in
  (* 1022 lambdas around a constant: program depth 1 + 1022 + 1 = 1024. *)
  let fitting = nested_lams 1022 leaf in
  assert_equal 1024 (Opt.program_nesting_depth fitting)
    ~msg:"1022 nested lams must measure 1024 (the pluc boundary)";
  (* One more lambda tips over. *)
  let over = nested_lams 1023 leaf in
  assert_equal 1025 (Opt.program_nesting_depth over)
    ~msg:"1023 nested lams must measure 1025 (over the pluc boundary)"

let test_guard_noop_shallow _ =
  let term =
    U.Apply
      ( U.Lambda (U.Name ("x", 1), U.Var (U.Name ("x", 1))),
        U.Constant (U.Integer (Z.of_int 41)) )
  in
  match Opt.ensure_encodable_depth term with
  | Some identical ->
      assert_bool "shallow terms must return physically unchanged"
        (identical == term)
  | None -> assert_failure "a shallow term must fit the depth limit"

(* Ruling 1 (lane 91 r10): type nesting in list/pair constants counts
   against the same 1024 budget (calibrated against pluc): a list-of-int
   constant under 1021 lambdas does not fit, under 1020 it does; a
   list-of-pair constant under 1019 does not fit; atoms add nothing. *)
let nested_const_lams n constant =
  let rec lams i body =
    if i <= 0 then body
    else lams (i - 1) (U.Lambda (U.Name ("x", i), body))
  in
  lams n (U.Constant constant)

let test_guard_type_nesting_list _ =
  let list_int = U.List (U.TyInteger, [ U.Integer Z.zero ]) in
  assert_equal 1024
    (Opt.program_nesting_depth (nested_const_lams 1020 list_int))
    ~msg:"1020 lams around a list-of-int constant measure 1024";
  assert_equal 1025
    (Opt.program_nesting_depth (nested_const_lams 1021 list_int))
    ~msg:"1021 lams around a list-of-int constant measure 1025";
  let fitting = nested_const_lams 10 list_int in
  assert_bool "a fitting list constant returns physically unchanged"
    (match Opt.ensure_encodable_depth fitting with
    | Some identical -> identical == fitting
    | None -> false)

let test_guard_type_nesting_pair _ =
  let pair_int =
    U.Pair (U.TyInteger, U.TyInteger, U.Integer Z.zero, U.Integer Z.zero)
  in
  assert_equal 1023
    (Opt.program_nesting_depth (nested_const_lams 1019 pair_int))
    ~msg:"1019 lams around a pair constant measure 1023 (loads)";
  assert_equal 1024
    (Opt.program_nesting_depth (nested_const_lams 1020 pair_int))
    ~msg:"1020 lams around a pair constant measure 1024 (loads)";
  assert_equal 1025
    (Opt.program_nesting_depth (nested_const_lams 1021 pair_int))
    ~msg:"1021 lams around a pair constant measure 1025 (refused)"

(* N2 (lane 91 r12): var/builtin/error leaves count 0, exactly as the
   pinned evaluator counts them (calibrated: leaf under 1023 lambdas
   loads, under 1024 it fails "Term nesting too deep"). Constants
   keep their type-tree count (test_depth_arithmetic covers that). *)
let nested_leaf_lams n leaf =
  let rec lams i body =
    if i <= 0 then body
    else lams (i - 1) (U.Lambda (U.Name (Printf.sprintf "x%d" i, i), body))
  in
  lams n leaf

let test_guard_leaf_depth_var_builtin_error _ =
  let leaves =
    [ ("var", U.Var (U.Name ("x0", 0))); ("builtin", U.Builtin U.AddInteger); ("error", U.Error) ]
  in
  List.iter
    (fun (label, leaf) ->
      assert_equal 1024
        (Opt.program_nesting_depth (nested_leaf_lams 1023 leaf))
        ~msg:(label ^ " leaf under 1023 lams measures 1024 (loads)");
      assert_equal 1025
        (Opt.program_nesting_depth (nested_leaf_lams 1024 leaf))
        ~msg:(label ^ " leaf under 1024 lams measures 1025 (refused)");
      let fitting = nested_leaf_lams 10 leaf in
      assert_bool (label ^ " leaf: a fitting term returns physically unchanged")
        (match Opt.ensure_encodable_depth fitting with
        | Some identical -> identical == fitting
        | None -> false))
    leaves

(* Lane 94 r31: every Apply node counts one level — the r14
   spine-collapse assumption is refuted at the encode stage. A
   1022-wide flat application bracket loads and a 1023-wide one fails
   "Term nesting too deep in flat encode" (pinned pluc): each argument
   adds one nesting level, so the 1022-wide boundary measures exactly
   1024 (loads). The lam/delay/force single-chain boundaries and 0
   leaves are unchanged (cells above). *)
let test_guard_apply_spine_counts_every_node _ =
  let head = U.Builtin U.AddInteger in
  let arg i = U.Constant (U.Integer (Z.of_int i)) in
  let rec spine term = function
    | 0 -> term
    | n -> spine (U.Apply (term, arg n)) (n - 1)
  in
  (* [addInteger 3 2 1]: three nested Applies over leaves. *)
  assert_equal 5
    (Opt.program_nesting_depth (spine head 3))
    ~msg:"a 3-wide spine measures program depth 5 (one level per Apply)";
  (* A 1022-wide flat bracket loads in pluc: the metric must agree. *)
  let wide1022 = spine head 1022 in
  assert_equal 1024
    (Opt.program_nesting_depth wide1022)
    ~msg:"a 1022-wide spine measures program depth 1024 (loads)";
  assert_bool "a 1022-wide spine returns physically unchanged"
    (match Opt.ensure_encodable_depth wide1022 with
    | Some identical -> identical == wide1022
    | None -> false);
  (* A 1023-wide flat bracket does not load: the guard routes it to
     rescue, which has nothing to share or fold here, and refuses
     loudly instead of emitting an unloadable artifact. *)
  let wide1023 = spine head 1023 in
  assert_equal 1025
    (Opt.program_nesting_depth wide1023)
    ~msg:"a 1023-wide spine measures program depth 1025 (refused)";
  assert_bool "a 1023-wide spine is refused, never passed through"
    (match Opt.ensure_encodable_depth wide1023 with
    | Some term -> term != wide1023
    | None -> true)

(* Nested ifThenElse quads: [(builtin ifThenElse) c <hole> e] nested k
   deep in the middle argument — the canonical shape of a wide-bracket
   ladder. Each rung is three nested Applies with shallow arms, adding
   two levels. *)
let rec nested_quads k hole =
  if k <= 0 then hole
  else
    nested_quads (k - 1)
      (U.Apply
         ( U.Apply
             ( U.Apply
                 (U.Builtin U.IfThenElse, U.Constant (U.Integer (Z.of_int 1))),
               hole ),
           U.Constant (U.Integer (Z.of_int 2)) ))

let test_guard_nested_quad_boundary _ =
  let leaf = U.Constant (U.Integer Z.zero) in
  (* Lane 94 r31: every Apply node counts, so a quad rung adds two
     levels (the constant arms are shallow): quads-k measures 2k+3.
     The old 1022-loads folklore was never pluc-verified; only the
     fitting case below is asserted unchanged, and test 9 pins the
     pluc-verified 400-quad load. *)
  assert_equal 23
    (Opt.program_nesting_depth (nested_quads 10 leaf))
    ~msg:"10 nested quads measure 23 (fits)";
  assert_equal 1025
    (Opt.program_nesting_depth (nested_quads 511 leaf))
    ~msg:"511 nested quads measure 1025 (over the limit)";
  assert_equal 2047
    (Opt.program_nesting_depth (nested_quads 1022 leaf))
    ~msg:"1022 nested quads measure 2047 (over the limit)";
  assert_equal 2049
    (Opt.program_nesting_depth (nested_quads 1023 leaf))
    ~msg:"1023 nested quads measure 2049 (over the limit)";
  let fitting = nested_quads 10 leaf in
  assert_bool "fitting nested quads return physically unchanged"
    (match Opt.ensure_encodable_depth fitting with
    | Some identical -> identical == fitting
    | None -> false);
  assert_bool "over-limit nested quads never pass through unchanged"
    (List.for_all
       (fun k ->
         let term = nested_quads k leaf in
         match Opt.ensure_encodable_depth term with
         | Some rescued -> rescued != term
         | None -> true)
       [511; 1022; 1023])

(* TLocated transparency is kept: a located inner Apply still counts
   its node. [(addInteger) 1 2]: two nested Applies over constants. *)
let test_guard_spine_sees_through_located _ =
  let loc = Cabol_common.Ast.dummy_loc in
  let inner =
    U.Apply (U.Builtin U.AddInteger, U.Constant (U.Integer (Z.of_int 1)))
  in
  let term =
    U.Apply
      (U.TLocated (loc, inner), U.Constant (U.Integer (Z.of_int 2)))
  in
  assert_equal 4 (Opt.program_nesting_depth term)
    ~msg:"a located inner Apply still counts its node"

(* End to end: 400 nested quads printed by the real printer load in
   the pinned pluc and pass the guard physically unchanged. Each rung
   adds two levels: 400 quads measure 803. *)
let test_guard_wide_spine_artifact_loads _ =
  let term = nested_quads 400 (U.Constant (U.Integer Z.zero)) in
  assert_equal 803 (Opt.program_nesting_depth term)
    ~msg:"400 nested quads measure 803";
  let text =
    Format.asprintf "%a"
      Cabol_uplc.Uplc_pp.pp_program
      { U.version = (1, 1, 0); term }
  in
  let _flat : bytes = pluc_load ~label:"400 nested quads" text in
  assert_bool "400 nested quads return physically unchanged"
    (match Opt.ensure_encodable_depth term with
    | Some identical -> identical == term
    | None -> false)

let test_repro_loads _ =
  List.iter
    (fun (rel, level) ->
      let level_name = match level with `O3 -> "default" | `O1 -> "-O1" in
      let label = Printf.sprintf "%s @%s" rel level_name in
      match compile ~level rel with
      | None -> assert_failure (label ^ ": repro must compile")
      | Some text ->
          let _flat : bytes = pluc_load ~label text in
          ())
    [ (cu214, `O3); (cu214, `O1); (fc05_fixture, `O3); (fc05_fixture, `O1) ]

(* Ruling 4 (lane 91 r10): the CU-214 row must evaluate the APPLIED
   instance (deployment values bound from a sidecar), not the curried
   audit form misapplied with the script context as its first argument.
   Non-matching values (nobody signs, deadline far past): both levels
   reject, and the agreement is over a true application. *)
let cu214_sidecar_miss =
  let owner_hex = String.concat "" (List.init 28 (fun _ -> "44")) in
  Printf.sprintf {|{"params":[{"name":"expiry","data":"1a000f423f"},{"name":"owner_pkh","data":"581c%s"}]}|}
    owner_hex

let test_repro_verdicts_agree _ =
  let ctx = Pluc.data_constant (spending_ctx_data ()) in
  let load ?sidecar_json rel level =
    let level_name = match level with `O3 -> "default" | `O1 -> "-O1" in
    let label = Printf.sprintf "%s @%s" rel level_name in
    match compile ?sidecar_json ~level rel with
    | None -> assert_failure (label ^ ": repro must compile")
    | Some text -> pluc_load ~label text
  in
  List.iter
    (fun (rel, sidecar_json) ->
      let v3 =
        pluc_eval_verdict ~label:(rel ^ " @default")
          (load ?sidecar_json rel `O3)
          ctx
      in
      let v1 =
        pluc_eval_verdict ~label:(rel ^ " @-O1") (load ?sidecar_json rel `O1) ctx
      in
      assert_equal v3 v1
        ~msg:(Printf.sprintf "%s: default and -O1 verdicts must agree" rel)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject"))
    [ (cu214, Some cu214_sidecar_miss); (fc05_fixture, None) ]

let contains_sub ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i = i + n <= m && (String.sub text i n = sub || go (i + 1)) in
  n = 0 || go 0

let tracked_sources () =
  let cmd =
    Printf.sprintf "git -C %s ls-files '*.clog'" (Filename.quote project_root)
  in
  let input = Unix.open_process_in cmd in
  let files = ref [] in
  (try
     while true do
       files := input_line input :: !files
     done
   with End_of_file -> ());
  (match Unix.close_process_in input with
  | Unix.WEXITED 0 -> ()
  | _ -> assert_failure "git ls-files *.clog failed");
  List.filter
    (fun rel -> not (contains_sub ~sub:"locked_fc01" rel))
    (List.rev !files)

let test_family_wide _ =
  let failures = ref [] in
  let compile_count = ref 0 in
  let files = tracked_sources () in
  assert_bool "tracked .clog census must be nonempty" (files <> []);
  List.iteri
    (fun i rel ->
      (if i mod 25 = 0 then
         Printf.eprintf "roundtrip: %d/%d\n%!" i (List.length files));
      List.iter
        (fun level ->
          let level_name = match level with `O3 -> "default" | `O1 -> "-O1" in
          let label = Printf.sprintf "%s @%s" rel level_name in
          match compile ~level rel with
          | None -> ()
          | Some text ->
              incr compile_count;
              (match pluc_try_load ~label text with
              | Ok _ -> ()
              | Error message -> failures := message :: !failures))
        [ `O3; `O1 ])
    files;
  Printf.eprintf "roundtrip: %d artifacts loaded, %d failures\n%!" !compile_count
    (List.length !failures);
  assert_bool
    ("artifacts that compile but do not load in pluc:\n"
    ^ String.concat "\n" (List.rev !failures))
    (!failures = [])

let suite =
  "cardalog pluc round-trip"
  >::: [
         "depth limit is 1024" >:: test_depth_limit;
         "depth arithmetic" >:: test_depth_arithmetic;
         "guard no-op on shallow terms" >:: test_guard_noop_shallow;
         "guard counts list type nesting" >:: test_guard_type_nesting_list;
         "guard counts pair type nesting" >:: test_guard_type_nesting_pair;
         "guard counts var builtin error leaves as zero"
         >:: test_guard_leaf_depth_var_builtin_error;
         "guard counts every apply node"
         >:: test_guard_apply_spine_counts_every_node;
         "guard nested quad boundary" >:: test_guard_nested_quad_boundary;
         "guard spine sees through located"
         >:: test_guard_spine_sees_through_located;
         "guard wide spine artifact loads"
         >:: test_guard_wide_spine_artifact_loads;
         "repro artifacts load at default and -O1" >:: test_repro_loads;
         "repro verdicts agree across levels" >:: test_repro_verdicts_agree;
         "every tracked source round-trips" >:: test_family_wide;
       ]

let () = run_test_tt_main suite
