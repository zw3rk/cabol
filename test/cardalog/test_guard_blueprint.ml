(* Guard-flags CLI regression (review round 1, F8): the product route
   emits a CIP-57 blueprint annotated with the effective check policy;
   other lowerers keep refusing unchecked classes. *)

open OUnit2

let project_root =
  let rec loop dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe =
  Filename.concat project_root
    "_build/default/src/cardalog/cardalog_main.exe"

let fixture =
  Filename.concat project_root
    "test/family/locked_fc01/family_vesting_claim.clog"

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let read_file path = In_channel.with_open_bin path In_channel.input_all

let run_cli argv =
  skip_if
    (not (Sys.file_exists cardalog_exe))
    "cardalog_main.exe not built";
  skip_if
    (Sys.command "command -v pluc >/dev/null 2>&1" <> 0)
    "pluc not on PATH";
  let err_path = Filename.temp_file "guard-blueprint" ".stderr" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let pid =
        Unix.create_process cardalog_exe argv Unix.stdin Unix.stdout
          (Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC; Unix.O_CREAT ]
             0o600)
      in
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file err_path))

let test_blueprint_records_policy _ =
  let dir = Filename.temp_file "guard-blueprint" "" in
  (try Sys.remove dir with Sys_error _ -> ());
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "fix.uplc") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "fix.blueprint.json") with
      | Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let uplc = Filename.concat dir "fix.uplc" in
      let blueprint = Filename.concat dir "fix.blueprint.json" in
      let code, _ =
        run_cli
          [| cardalog_exe; "compile"; fixture; "-o"; uplc;
             "--unchecked=purpose"; "--blueprint"; blueprint |]
      in
      assert_equal ~printer:string_of_int 0 code;
      let json = Yojson.Safe.from_file blueprint in
      let open Yojson.Safe.Util in
      assert_equal
        ~printer:(fun names -> String.concat "," names)
        [ "purpose" ]
        (List.map to_string (to_list (member "unchecked" json)));
      let validators = to_list (member "validators" json) in
      assert_equal ~printer:string_of_int 1 (List.length validators);
      let validator = List.hd validators in
      assert_bool "compiledCode" (to_string (member "compiledCode" validator) <> "");
      assert_bool "buildFingerprint"
        (to_string (member "buildFingerprint" json) <> ""))

let test_blueprint_all_on _ =
  let dir = Filename.temp_file "guard-blueprint" "" in
  (try Sys.remove dir with Sys_error _ -> ());
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "on.uplc") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "on.blueprint.json") with
      | Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let uplc = Filename.concat dir "on.uplc" in
      let blueprint = Filename.concat dir "on.blueprint.json" in
      let code, _ =
        run_cli
          [| cardalog_exe; "compile"; fixture; "-o"; uplc; "--blueprint";
             blueprint |]
      in
      assert_equal ~printer:string_of_int 0 code;
      let json = Yojson.Safe.from_file blueprint in
      let open Yojson.Safe.Util in
      assert_equal ~printer:(fun s -> s) "null"
        (Yojson.Safe.to_string (member "unchecked" json)))

let test_blueprint_refusal _ =
  let dir = Filename.temp_file "guard-blueprint" "" in
  (try Sys.remove dir with Sys_error _ -> ());
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "other.clog") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "other.uplc") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "other.blueprint.json") with
      | Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let src = Filename.concat dir "other.clog" in
      let oc = open_out src in
      Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
          output_string oc ":- unchecked(purpose).\n");
      let uplc = Filename.concat dir "other.uplc" in
      let blueprint = Filename.concat dir "other.blueprint.json" in
      let code, stderr =
        run_cli
          [| cardalog_exe; "compile"; src; "-o"; uplc; "--blueprint";
             blueprint |]
      in
      assert_bool "refused" (code <> 0);
      assert_bool "code" (contains stderr "CLOG-E2840");
      assert_bool "refusal" (contains stderr "refuses unchecked check classes");
      assert_bool "route" (contains stderr "surface");
      assert_bool "no blueprint" (not (Sys.file_exists blueprint)))

let suite =
  "guard blueprint"
  >::: [
         "records policy" >:: test_blueprint_records_policy;
         "all on" >:: test_blueprint_all_on;
         "refusal" >:: test_blueprint_refusal;
       ]

let () = run_test_tt_main suite
