(* M39 — one process/pluc harness remains in karda_tooling.

   karda_tooling carried a second hand-rolled bounded process harness
   (run_bounded_process: pipes, waits, terminate-and-reap, its own output
   limit) next to the shared substrate harness
   [Cabol_backend.Pluc_process.run_contained]. The serializer and its
   parse-only validator now run on [run_contained]; the hand-rolled harness
   is deleted. The pinned message contract of
   [test_tooling_cli.test_serialization_failures_are_bounded] (executable
   not found / timed out after N / output exceeded N / exit status / empty
   output / validation failure) is preserved byte-for-byte.

   Test law trio:
   + code-shape: karda_tooling runs pluc through Pluc_process.run_contained
     and no longer spawns processes directly; behavioral: a serializer run
     through the single harness yields available flat bytes.
   - n/a (harness consolidation: there is no refusal diagnostic to pin; the
     bounded-failure messages are already pinned by test_tooling_cli).
   R reg_M39_single_harness_run pins a successful serializer run through
     the single contained harness. *)

open OUnit2

module U = Yojson.Safe.Util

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

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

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

(** + M39: karda_tooling spawns no processes directly; everything goes
    through Pluc_process.run_contained. *)
let test_M39_single_harness_code_shape _ =
  let tooling_src = read_project_file "src/karda/karda_tooling.ml" in
  assert_bool "tooling runs the serializer through run_contained"
    (contains_sub ~sub:"Pluc_process.run_contained" tooling_src);
  assert_bool "no direct Unix.create_process left in tooling"
    (not (contains_sub ~sub:"Unix.create_process" tooling_src));
  assert_bool "no raw Sys.command left in tooling"
    (not (contains_sub ~sub:"Sys.command" tooling_src));
  assert_bool "the hand-rolled harness is deleted"
    (not (contains_sub ~sub:"run_bounded_process" tooling_src))

(** R reg_M39_single_harness_run — a serializer run through the single
    contained harness: the tooling report shows available flat and
    double-CBOR bytes. Uses the same deterministic fake serializer script
    the tooling suite pins with (real pluc 0.2.0's own echo output does not
    survive its strict parse-only roundtrip, which is the pre-existing
    reason flat sizes read "unavailable" with the real binary). *)
let reg_M39_single_harness_run _ctx =
  let serializer = Filename.temp_file "karda-m39-ser-" ".sh" in
  let oc = open_out_bin serializer in
  output_string oc
    "#!/bin/sh\ncase \"$1\" in\n  --echo) printf '\\001\\002\\003\\004\\005' ;;\n  --input-format) exit 0 ;;\n  *) exit 99 ;;\nesac\n";
  close_out oc;
  Unix.chmod serializer 0o700;
  let source_path =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-m39-%d.karda" (Unix.getpid ()))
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
        ">";
        Filename.quote stdout_path;
        "2>/dev/null" ]
  in
  let status =
    Sys.command
      (Printf.sprintf "KARDA_TOOLING_SERIALIZER=%s %s" (Filename.quote serializer)
         command)
  in
  let text =
    try
      let ic = open_in_bin stdout_path in
      let n = in_channel_length ic in
      let s = really_input_string ic n in
      close_in ic;
      s
    with _ -> ""
  in
  (try Sys.remove serializer with _ -> ());
  (try Sys.remove source_path with _ -> ());
  (try Sys.remove stdout_path with _ -> ());
  assert_equal ~printer:string_of_int ~msg:"plan exit" 0 status;
  let json = Yojson.Safe.from_string text in
  let artifact = U.member "artifact" json in
  let flat = U.member "flat" artifact in
  assert_equal ~msg:"flat status through the single harness" "available"
    (U.member "status" flat |> U.to_string);
  let double_cbor = U.member "double_cbor" artifact in
  assert_equal ~msg:"double_cbor status" "available"
    (U.member "status" double_cbor |> U.to_string)

let suite =
  "karda M39 single contained harness" >::: [
    "M39 single harness code shape" >:: test_M39_single_harness_code_shape;
    "reg_M39_single_harness_run" >:: reg_M39_single_harness_run;
    (* - n/a: harness consolidation has no refusal diagnostic of its own;
       the bounded-failure messages stay pinned by test_tooling_cli. *)
  ]

let () = run_test_tt_main suite
