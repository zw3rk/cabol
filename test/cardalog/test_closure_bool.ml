(* Value regressions for the owned validity readers. A malformed closure
   is the script error on a positive call, on a call that is followed by
   an accepting alternative, and under negation. A well-formed closure
   whose endpoint misses the comparison stays a plain false, so the
   alternative can accept and negation can succeed. An infinite bound
   does not read the closure. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process

let z n = Z.of_int n
let i n = U.I (z n)
let constr tag fields = U.Constr (z tag, fields)

let finite t = constr 1 [ i t ]
let neg_inf = constr 0 []
let pos_inf = constr 2 []
let opened = constr 0 []
let closed = constr 1 []
let bound extended closure = constr 0 [ extended; closure ]
let interval lower upper = constr 0 [ lower; upper ]

let base_ctx =
  F.to_script_context_data
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cust" })

let with_range range =
  match base_ctx with
  | U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; info ]) ->
      let fields =
        List.mapi (fun index field -> if index = 7 then range else field) fields
      in
      U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; info ])
  | _ -> failwith "script context shape"

let lower_range lower_bound =
  with_range (interval lower_bound (bound (finite 9_000_000) closed))

let upper_range upper_bound =
  with_range (interval (bound (finite 0) closed) upper_bound)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"clog_closure_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let assert_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && contains_sub ~sub:"(con unit ())" output)

let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

let compile ~label source =
  let path = Filename.temp_file "clog_closure_" ".clog" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
      match Cabol_cardalog.Cardalog_tooling.compile_bounded_auth ~input_file:path with
      | Ok artifact -> artifact.Cabol_cardalog.Cardalog_tooling.uplc_text
      | Error message -> assert_failure (label ^ ": compile failed: " ^ message))

let lower_positive =
  {|:- module(closure_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_start(Tx, 1000).
|}

let upper_positive =
  {|:- module(closure_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_end(Tx, 2000).
|}

let lower_fallback =
  {|:- module(fallback_closure, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(raw_endpoint/2).
:- argument(raw_endpoint/2, 1, validity_range, in).
:- argument(raw_endpoint/2, 2, integer, out).
:- determinism(raw_endpoint/2, semidet).
raw_endpoint(interval(bound(finite(B), _), _), B).
go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_start(Tx, 1000).
go(script_context(Tx, _, spending_script(_, _))) :- tx_info_range(Tx, Range), raw_endpoint(Range, 1000).
|}

let upper_fallback =
  {|:- module(fallback_closure, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(raw_endpoint/2).
:- argument(raw_endpoint/2, 1, validity_range, in).
:- argument(raw_endpoint/2, 2, integer, out).
:- determinism(raw_endpoint/2, semidet).
raw_endpoint(interval(_, bound(finite(B), _)), B).
go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_end(Tx, 2000).
go(script_context(Tx, _, spending_script(_, _))) :- tx_info_range(Tx, Range), raw_endpoint(Range, 2000).
|}

let lower_negated =
  {|:- module(closure_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :- not(tx_validity_start(Tx, 1000)).
|}

let upper_negated =
  {|:- module(closure_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :- not(tx_validity_end(Tx, 2000)).
|}

let bad_bounds time =
  [
    ("tag 3", bound (finite time) (constr 3 []));
    ("tag 127", bound (finite time) (constr 127 []));
    ("constr 0 with a field", bound (finite time) (constr 0 [ i 5 ]));
    ("constr 1 with a field", bound (finite time) (constr 1 [ i 5 ]));
    ("integer closure", bound (finite time) (i 5));
  ]

let check_bad ~label program range_of time =
  List.iter
    (fun (name, bound_value) ->
      assert_check ~label:(label ^ " " ^ name) program (range_of bound_value))
    (bad_bounds time)

let test_lower_positive _ =
  let program = compile ~label:"lower positive" lower_positive in
  assert_accept ~label:"lower closed 1000" program
    (lower_range (bound (finite 1000) closed));
  assert_accept ~label:"lower open 999" program
    (lower_range (bound (finite 999) opened));
  assert_check ~label:"lower closed 999" program
    (lower_range (bound (finite 999) closed));
  assert_check ~label:"lower open 1000" program
    (lower_range (bound (finite 1000) opened));
  assert_check ~label:"lower neginf integer closure" program
    (lower_range (bound neg_inf (i 5)));
  check_bad ~label:"lower positive" program lower_range 1000

let test_upper_positive _ =
  let program = compile ~label:"upper positive" upper_positive in
  assert_accept ~label:"upper closed 2000" program
    (upper_range (bound (finite 2000) closed));
  assert_accept ~label:"upper open 2001" program
    (upper_range (bound (finite 2001) opened));
  assert_check ~label:"upper closed 2001" program
    (upper_range (bound (finite 2001) closed));
  assert_check ~label:"upper open 2000" program
    (upper_range (bound (finite 2000) opened));
  assert_check ~label:"upper posinf integer closure" program
    (upper_range (bound pos_inf (i 5)));
  check_bad ~label:"upper positive" program upper_range 2000

let test_lower_fallback _ =
  let program = compile ~label:"lower fallback" lower_fallback in
  assert_accept ~label:"fallback lower closed 1000" program
    (lower_range (bound (finite 1000) closed));
  assert_accept ~label:"fallback lower open 999" program
    (lower_range (bound (finite 999) opened));
  (* The library clause misses (effective 1001). The raw finite read of
     1000 accepts. A malformed closure must not reach that clause. *)
  assert_accept ~label:"fallback lower open 1000" program
    (lower_range (bound (finite 1000) opened));
  assert_check ~label:"fallback lower closed 999" program
    (lower_range (bound (finite 999) closed));
  assert_check ~label:"fallback lower neginf" program
    (lower_range (bound neg_inf (i 5)));
  check_bad ~label:"fallback lower" program lower_range 1000

let test_upper_fallback _ =
  let program = compile ~label:"upper fallback" upper_fallback in
  assert_accept ~label:"fallback upper closed 2000" program
    (upper_range (bound (finite 2000) closed));
  assert_accept ~label:"fallback upper open 2001" program
    (upper_range (bound (finite 2001) opened));
  assert_accept ~label:"fallback upper open 2000" program
    (upper_range (bound (finite 2000) opened));
  assert_check ~label:"fallback upper closed 2001" program
    (upper_range (bound (finite 2001) closed));
  assert_check ~label:"fallback upper posinf" program
    (upper_range (bound pos_inf (i 5)));
  check_bad ~label:"fallback upper" program upper_range 2000

let test_lower_negated _ =
  let program = compile ~label:"lower negated" lower_negated in
  assert_check ~label:"not lower closed 1000" program
    (lower_range (bound (finite 1000) closed));
  assert_check ~label:"not lower open 999" program
    (lower_range (bound (finite 999) opened));
  assert_accept ~label:"not lower open 1000" program
    (lower_range (bound (finite 1000) opened));
  assert_accept ~label:"not lower closed 999" program
    (lower_range (bound (finite 999) closed));
  assert_accept ~label:"not lower neginf tag 3" program
    (lower_range (bound neg_inf (constr 3 [])));
  assert_accept ~label:"not lower neginf integer" program
    (lower_range (bound neg_inf (i 5)));
  check_bad ~label:"not lower" program lower_range 1000

let test_upper_negated _ =
  let program = compile ~label:"upper negated" upper_negated in
  assert_check ~label:"not upper closed 2000" program
    (upper_range (bound (finite 2000) closed));
  assert_check ~label:"not upper open 2001" program
    (upper_range (bound (finite 2001) opened));
  assert_accept ~label:"not upper open 2000" program
    (upper_range (bound (finite 2000) opened));
  assert_accept ~label:"not upper closed 2001" program
    (upper_range (bound (finite 2001) closed));
  assert_accept ~label:"not upper posinf tag 127" program
    (upper_range (bound pos_inf (constr 127 [])));
  assert_accept ~label:"not upper posinf integer" program
    (upper_range (bound pos_inf (i 5)));
  check_bad ~label:"not upper" program upper_range 2000

(* M3: reviewer closure-outvar-positive probe, byte for byte. *)

let src_outvar_positive =
  ":- module(user_probe, [go/1]).
"
  ^ ":- use_module(cardano_plutus_v3).
"
  ^ ":- plutus(v3).
"
  ^ ":- export_validator(go/1).
"
  ^ "go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_start(Tx, From), From >= 1000.
"

(* M3: reviewer closure-outvar-positive contexts. *)

let arg_outvar_opened =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 0 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 [B "
  ^ "#62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_outvar_closed =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 [B "
  ^ "#62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_outvar_tag2 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 2 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 [B "
  ^ "#62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_outvar_opened_fields =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 0 [I 5]], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 [B "
  ^ "#62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_outvar_closed_fields =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 [I 5]], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 [B "
  ^ "#62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_outvar_integer =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], I 5], Constr 0 "
  ^ "[Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 [B "
  ^ "#62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

module CP = Cabol_common.Check_policy
module Lower = Cabol_cardalog.Locked_lower
module OL = Cabol_common.Optimization_level

let read_bin_m3 path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr_m3 fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_pluc_m3 uplc_path arg =
  assert_bool "pluc is required for closure outvar regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "clog-m3-pluc" ".stdout" in
  let err_path = Filename.temp_file "clog-m3-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr_m3 out_fd;
      close_noerr_m3 err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg"; arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr_m3 out_fd;
      close_noerr_m3 err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_bin_m3 out_path, read_bin_m3 err_path))

type verdict_m3 = Accept | Reject of string

let contains_m3 hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let classify_m3 label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains_m3 stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains_m3 blob "Encountered error term" then Reject "check"
  else if contains_m3 blob "Type mismatch:" || contains_m3 blob "Evaluation error:"
  then Reject "evaluator"
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let policy_off_m3 name =
  match CP.add_unchecked CP.empty_cli name with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let policy_all_m3 =
  let add cli name =
    match CP.add_unchecked cli name with
    | Error msg -> assert_failure msg
    | Ok cli -> cli
  in
  CP.merge
    ~cli:(List.fold_left add CP.empty_cli [ "ledger-context"; "fault-guards"; "purpose" ])
    ~source:[]

let compile_m3 ~label source policy level =
  let path = Filename.temp_file "clog_m3_" ".clog" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
      let compiled =
        Lower.with_policy policy (fun () ->
            Lower.compile_with ~requested_optimization:level ~filename:path source)
      in
      match compiled with
      | Error error ->
          assert_failure (label ^ ": compile: " ^ error.code ^ ": " ^ error.message)
      | Ok compiled -> (
          match compiled.outcome.Cabol_backend.Compile.artifacts with
          | None -> assert_failure (label ^ ": no artifacts")
          | Some _
            when Cabol_backend.Diagnostic.has_error
                   compiled.outcome.Cabol_backend.Compile.diagnostics ->
              assert_failure (label ^ ": backend errors")
          | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text))

let assert_verdict_m3 label expected actual =
  let show = function Accept -> "accept" | Reject k -> "reject/" ^ k in
  assert_equal ~msg:label ~printer:show expected actual

(* M3: the owned closure keeps its tag selection under every policy. A
   recognized tag with a nonempty field list rejects with the script
   error while the ledger-context class is on, and accepts with it off;
   ordinary tag and kind behavior is unchanged. The unknown tag
   (Constr 2 [], the locked rejection control) rejects everywhere. An
   integer closure rejects with the script error where the kind test
   runs and faults where the ledger-context or fault-guards class drops
   it. Every verdict is pluc on compiled UPLC bytes, at -O 0 and -O 3,
   with each check class off alone and all three off. *)
let test_outvar_positive _ =
  let levels = [ ("O0", OL.O0); ("O3", OL.O3) ] in
  let policies =
    [ ("checked", CP.all_on);
      ("ledger", policy_off_m3 "ledger-context");
      ("fault", policy_off_m3 "fault-guards");
      ("purpose", policy_off_m3 "purpose"); ("all", policy_all_m3) ]
  in
  List.iter
    (fun (level_name, level) ->
      List.iter
        (fun (profile, policy) ->
          let label = "m3-outvar/" ^ level_name ^ "/" ^ profile in
          let uplc = compile_m3 ~label src_outvar_positive policy level in
          let uplc_path = Filename.temp_file "clog-m3-uplc" ".uplc" in
          let oc = open_out uplc_path in
          output_string oc uplc;
          close_out oc;
          Fun.protect
            ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
            (fun () ->
              let check name arg expected =
                assert_verdict_m3 (label ^ "/" ^ name) expected
                  (classify_m3 (label ^ "/" ^ name) (run_pluc_m3 uplc_path arg))
              in
              check "opened" arg_outvar_opened Accept;
              check "closed" arg_outvar_closed Accept;
              check "tag2" arg_outvar_tag2 (Reject "check");
              (match profile with
              | "ledger" | "all" ->
                  check "opened-fields" arg_outvar_opened_fields Accept;
                  check "closed-fields" arg_outvar_closed_fields Accept
              | _ ->
                  check "opened-fields" arg_outvar_opened_fields (Reject "check");
                  check "closed-fields" arg_outvar_closed_fields (Reject "check"));
              (match profile with
              | "checked" | "purpose" ->
                  check "integer" arg_outvar_integer (Reject "check")
              | _ -> check "integer" arg_outvar_integer (Reject "evaluator"))))
        policies)
    levels

let suite =
  "cardalog validity closure" >::: [
    "positive lower" >:: test_lower_positive;
    "positive upper" >:: test_upper_positive;
    "fallback lower" >:: test_lower_fallback;
    "fallback upper" >:: test_upper_fallback;
    "negated lower" >:: test_lower_negated;
    "negated upper" >:: test_upper_negated;
    "outvar positive" >:: test_outvar_positive;
  ]

let () = run_test_tt_main suite
