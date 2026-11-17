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
let compile ~level rel =
  let path = Filename.concat project_root rel in
  let level_opt =
    match level with
    | `O3 -> Some Cabol_common.Optimization_level.O3
    | `O1 -> Some Cabol_common.Optimization_level.O1
  in
  match
    Tooling.compile_bounded_auth_structured_with
      ~requested_optimization:level_opt ~params_sidecar:None ~input_file:path
  with
  | Error _ -> None
  | Ok artifact -> Some artifact.Tooling.uplc_text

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
  assert_bool "shallow terms must return physically unchanged"
    (Opt.ensure_encodable_depth term == term)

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

let test_repro_verdicts_agree _ =
  let ctx = Pluc.data_constant (spending_ctx_data ()) in
  List.iter
    (fun rel ->
      let load level =
        let level_name = match level with `O3 -> "default" | `O1 -> "-O1" in
        let label = Printf.sprintf "%s @%s" rel level_name in
        match compile ~level rel with
        | None -> assert_failure (label ^ ": repro must compile")
        | Some text -> pluc_load ~label text
      in
      let v3 = pluc_eval_verdict ~label:(rel ^ " @default") (load `O3) ctx in
      let v1 = pluc_eval_verdict ~label:(rel ^ " @-O1") (load `O1) ctx in
      assert_equal v3 v1
        ~msg:(Printf.sprintf "%s: default and -O1 verdicts must agree" rel)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject"))
    [ cu214; fc05_fixture ]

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
         "repro artifacts load at default and -O1" >:: test_repro_loads;
         "repro verdicts agree across levels" >:: test_repro_verdicts_agree;
         "every tracked source round-trips" >:: test_family_wide;
       ]

let () = run_test_tt_main suite
