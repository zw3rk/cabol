(* M40 — flat validator/serializer failure causes are propagated.

   karda_tooling used to collapse every flat validator failure into one
   generic message ("could not be started", or the bare validation-failure
   line) guarded by blanket [with _] handlers. With the single contained
   harness (M39) the causes are available and are now propagated:
   - a validation failure reason carries pluc's own first diagnostic line
     after the (unchanged) check name;
   - a serializer non-zero exit names the status and, when the tool printed
     a diagnostic, why;
   - containment failures without a dedicated mapping carry the substrate's
     cause text instead of a bare "could not be started".

   Test law trio (pluc-dependent cases skip when pluc is absent):
   + a real validator failure reports pluc's cause in the JSON reason.
   - the generic-only message form is gone from karda_tooling (shape) and
     the failing reason is the cause-bearing form (behavior).
   R reg_M40_cause_in_reason pins the exact cause-bearing reason. *)

open OUnit2

module U = Yojson.Safe.Util

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let read_project_file rel =
  let root =
    let rec loop directory =
      if Sys.file_exists (Filename.concat directory "dune-project") then
        directory
      else
        let parent = Filename.dirname directory in
        if parent = directory then failwith "project root not found"
        else loop parent
    in
    loop (Filename.dirname Sys.executable_name)
  in
  let path = Filename.concat root rel in
  let ic = open_in_bin path in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  data

let karda_exe =
  let executable =
    if Filename.is_relative Sys.executable_name then
      Filename.concat (Sys.getcwd ()) Sys.executable_name
    else Sys.executable_name
  in
  let rec find directory =
    let candidate = Filename.concat directory "src/karda/karda_main.exe" in
    if Sys.file_exists candidate then candidate
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "karda_main.exe not found"
      else find parent
  in
  find (Filename.dirname executable)

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

(** Run [karda plan] on the FC01 source and return (exit, artifact-flat
    JSON). With [~serializer] the named executable is the flat serializer
    (and validator) via KARDA_TOOLING_SERIALIZER; otherwise the real pluc. *)
let plan_with_serializer ?serializer () =
  let source_path =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-m40-%d.karda" (Unix.getpid ()))
  in
  let oc = open_out_bin source_path in
  output_string oc fc01_source;
  close_out oc;
  let stdout_path = source_path ^ ".out" in
  let command =
    String.concat " "
      [ Filename.quote karda_exe; "plan"; Filename.quote source_path;
        "--flagship"; "fc01"; "--guard-id"; "x"; "--maximum"; "8";
        "--beneficiary"; "b"; "--minimum"; "5"; "--deadline"; "10";
        ">"; Filename.quote stdout_path; "2>/dev/null" ]
  in
  let command =
    match serializer with
    | None -> command
    | Some path ->
        Printf.sprintf "KARDA_TOOLING_SERIALIZER=%s %s" (Filename.quote path)
          command
  in
  let status = Sys.command command in
  let text =
    try
      let ic = open_in_bin stdout_path in
      let n = in_channel_length ic in
      let s = really_input_string ic n in
      close_in ic;
      s
    with _ -> ""
  in
  (try Sys.remove source_path with _ -> ());
  (try Sys.remove stdout_path with _ -> ());
  let flat =
    match Yojson.Safe.from_string text with
    | exception _ -> `String "unparseable"
    | json ->
        let artifact = U.member "artifact" json in
        U.member "flat" artifact
  in
  (status, flat)

let plan_with_default_serializer () = plan_with_serializer ()

(** A serializer whose [--echo] output is a valid Flat program (version
    1.1.0, [error]: bytes 01 01 00 61) followed by one trailing byte (0xff),
    and whose validation calls are answered by the real pluc. Flat requires
    the program to end at its padding, so the real validator rejects the
    trailing byte with its own "Extra data after program" diagnostic.
    (Until the pluc pin of 2026-10-14 the old evaluator rejected every Flat
    program with this message, so the real serializer output served as the
    failing input; that was an evaluator defect, not an invalid input.) *)
let with_trailing_data_serializer f =
  let serializer = Filename.temp_file "karda-m40-ser-" ".sh" in
  let oc = open_out_bin serializer in
  output_string oc
    "#!/bin/sh\ncase \"$1\" in\n  --echo) printf '\\001\\001\\000\\141\\377' ;;\n  *) exec pluc \"$@\" ;;\nesac\n";
  close_out oc;
  Unix.chmod serializer 0o700;
  Fun.protect
    ~finally:(fun () -> try Sys.remove serializer with _ -> ())
    (fun () -> f serializer)

let failing_plan () =
  with_trailing_data_serializer (fun serializer ->
      plan_with_serializer ~serializer ())

let base_message =
  "pluc --output-format flat bytes failed pluc --input-format flat --parse-only validation"

let cause_line = "Parse error: Extra data after program"

(** + M40: a validator failure reports its cause. *)
let test_M40_validator_reports_cause _ctx =
  if pluc_on_path () then
    let status, flat = failing_plan () in
    assert_equal ~printer:string_of_int ~msg:"plan exit" 0 status;
    assert_equal ~msg:"flat status" "unavailable"
      (U.member "status" flat |> U.to_string);
    let reason = U.member "reason" flat |> U.to_string in
    assert_bool "reason names the check"
      (contains_sub ~sub:base_message reason);
    assert_bool "reason carries pluc's own diagnostic"
      (contains_sub ~sub:cause_line reason)
  else skip_if true "pluc not on PATH"

(** - M40: the generic-only message is gone from karda_tooling. *)
let test_M40_generic_only_message_gone _ctx =
  let tooling_src = read_project_file "src/karda/karda_tooling.ml" in
  assert_bool "no bare could-not-be-started literal remains"
    (not (contains_sub ~sub:"could not be started\"" tooling_src));
  assert_bool "cause-bearing form is present"
    (contains_sub ~sub:"could not be started: %s" tooling_src);
  if pluc_on_path () then
    let _status, flat = failing_plan () in
    let reason = U.member "reason" flat |> U.to_string in
    assert_bool "reason is not the bare check name"
      (reason <> base_message)
  else skip_if true "pluc not on PATH"

(** R reg_M40_cause_in_reason — pins the exact cause-bearing reason. *)
let reg_M40_cause_in_reason _ctx =
  if pluc_on_path () then
    let _status, flat = failing_plan () in
    assert_equal ~msg:"exact cause-bearing reason"
      (base_message ^ ": " ^ cause_line)
      (U.member "reason" flat |> U.to_string)
  else skip_if true "pluc not on PATH"

(** + M40: the real serializer's Flat output passes the real validator, so
    the flat artifact is available (this fails under the pre-2026-10-14
    evaluator, whose Flat decoder rejected every program). *)
let test_M40_real_flat_validates _ctx =
  if pluc_on_path () then
    let status, flat = plan_with_default_serializer () in
    assert_equal ~printer:string_of_int ~msg:"plan exit" 0 status;
    assert_equal ~msg:"flat status" "available"
      (U.member "status" flat |> U.to_string)
  else skip_if true "pluc not on PATH"

let suite =
  "karda M40 propagated serializer causes" >::: [
    "M40 validator reports cause" >:: test_M40_validator_reports_cause;
    "M40 generic-only message gone" >:: test_M40_generic_only_message_gone;
    "reg_M40_cause_in_reason" >:: reg_M40_cause_in_reason;
    "M40 real flat validates" >:: test_M40_real_flat_validates;
  ]

let () = run_test_tt_main suite
