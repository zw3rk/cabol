(* PasCard corpus pin consistency (lane 88 r28, review r26 B1(b)).

   Every PasCard row of corpus-idiomatic/cardano-2026-08-29/coverage.jsonl
   pins its tracked source via [artifact_sha256]. Transcribed pins rot
   (r26 REVIEW B1(b): three PasCard pins did not match their files), so
   this cell fails when any pinned sha is malformed (not 64 lowercase hex),
   points at a missing file, or does not equal the sha256 of the file
   bytes. Scope is [language = "pascard"]: other languages' rows belong to
   their lanes. *)

open OUnit2

(* Workspace root discovered from the executable location (rb01 pattern):
   resolves to the source tree that holds the corpus. *)
let workspace_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let repo_path rel = Filename.concat workspace_root rel

let coverage_path =
  repo_path
    "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl"

let read_bytes path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      really_input_string ic n)

let is_hex64 s =
  String.length s = 64
  && String.for_all
       (fun c ->
         ('0' <= c && c <= '9') || ('a' <= c && c <= 'f'))
       s

let check_row line =
  let json = Yojson.Safe.from_string line in
  let open Yojson.Safe.Util in
  let lang = json |> member "language" |> to_string in
  if lang <> "pascard" then None
  else
    let artifact = json |> member "artifact" |> to_string in
    let pin = json |> member "artifact_sha256" |> to_string in
    if not (is_hex64 pin) then
      Some (Printf.sprintf "%s :: PIN MALFORMED %S" artifact pin)
    else
      let path = repo_path artifact in
      if not (Sys.file_exists path) then
        Some (Printf.sprintf "%s :: FILE MISSING" artifact)
      else
        let actual = Cabol_common.Sha256.hex_string (read_bytes path) in
        if actual <> pin then
          Some
            (Printf.sprintf "%s :: MISMATCH pin=%s actual=%s" artifact pin
               actual)
        else None

let test_pascard_pins_match _ =
  let ic = open_in coverage_path in
  let rows =
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let acc = ref [] in
        (try
           while true do
             let line = input_line ic in
             if String.trim line <> "" then acc := line :: !acc
           done
         with End_of_file -> ());
        List.rev !acc)
  in
  assert_bool "coverage.jsonl is non-empty" (rows <> []);
  let failures = List.filter_map check_row rows in
  let rec take n = function
    | [] -> []
    | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
  in
  let shown = take 10 failures in
  let detail =
    if failures = [] then ""
    else
      Printf.sprintf "%d pin failure(s):\n%s%s" (List.length failures)
        (String.concat "\n" shown)
        (if List.length failures > List.length shown then "\n..." else "")
  in
  assert_equal ~msg:"pascard artifact_sha256 pins match their files"
    ~printer:(fun s -> s)
    "" detail;
  assert_equal ~msg:"no pin failures" [] failures

let suite =
  "corpus pin consistency"
  >::: [ "pascard artifact_sha256 pins match their files"
         >:: test_pascard_pins_match ]

let () = run_test_tt_main suite
