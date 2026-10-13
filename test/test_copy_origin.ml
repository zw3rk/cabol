(** EP-CABOL M5: COPY resolves from the containing file's directory first,
    then -I directories, never the working directory (AUTH LD-C7). *)

open OUnit2

module Preprocessor = Cabol_preprocessor.Preprocessor

let collision_src = "test/fixtures/source_origin/collision.cabol"

let contains haystack needle =
  let ( <= ) = ( <= ) in
  let h = String.length haystack and n = String.length needle in
  let rec loop i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else loop (i + 1)
  in
  n <= h && loop 0

(** WO M5 check: parses from the repository root with no -I. The
    copybook sits next to the source, not in the working directory. *)
let test_collision_from_root_no_include _ =
  match
    Cabol_parser.Parse.parse_file ~copy_dirs:[] collision_src
  with
  | Ok _ -> ()
  | Error err ->
      assert_failure
        (Printf.sprintf "collision.cabol should parse from root with no -I: %s"
           (Cabol_parser.Parse.format_error err))

let write_file path content =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out oc)
    (fun () -> output_string oc content)

let with_temp_dir prefix f =
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "%s%d" prefix (Unix.getpid ()))
  in
  let rec fresh n =
    let dir = Printf.sprintf "%s-%d" base n in
    if Sys.file_exists dir then fresh (n + 1)
    else (Unix.mkdir dir 0o755; dir)
  in
  let dir = fresh 0 in
  Fun.protect ~finally:(fun () ->
    Array.iter
      (fun entry ->
        if entry <> "." && entry <> ".." then
          Sys.remove (Filename.concat dir entry))
      (Sys.readdir dir);
    Unix.rmdir dir) (fun () -> f dir)

(** The containing file's directory wins over -I. *)
let test_containing_dir_first _ =
  with_temp_dir "epcabol-copy-a-" (fun dir_a ->
    with_temp_dir "epcabol-copy-b-" (fun dir_b ->
      write_file
        (Filename.concat dir_a "shadow.cpy")
        "      * marker: ADJACENT-COPYBOOK\n       01 ADJ-F PIC X(1).\n";
      write_file
        (Filename.concat dir_b "shadow.cpy")
        "      * marker: INCLUDE-COPYBOOK\n       01 INC-F PIC X(1).\n";
      let src = Filename.concat dir_a "use.cabol" in
      let content = "       COPY shadow.\n" in
      write_file src content;
      let expanded =
        Preprocessor.preprocess_file ~copy_dirs:[ dir_b ] ~filename:src
          ~content
      in
      assert_bool
        ("containing dir should win over -I, got:\n" ^ expanded)
        (contains expanded "ADJACENT-COPYBOOK")))

(** The working directory is never searched, even when it holds the
    only copy of the copybook. *)
let test_cwd_never_searched _ =
  with_temp_dir "epcabol-copy-src-" (fun dir_src ->
    with_temp_dir "epcabol-copy-cwd-" (fun dir_cwd ->
      let src = Filename.concat dir_src "use.cabol" in
      write_file src "       COPY only_in_cwd.\n";
      write_file
        (Filename.concat dir_cwd "only_in_cwd.cpy")
        "       01 CWD-F PIC X(1).\n";
      let old_cwd = Sys.getcwd () in
      Fun.protect
        ~finally:(fun () -> Unix.chdir old_cwd)
        (fun () ->
          Unix.chdir dir_cwd;
          (match
             Preprocessor.preprocess_file ~copy_dirs:[] ~filename:src
               ~content:"       COPY only_in_cwd.\n"
           with
          | expanded ->
              assert_failure
                ("CWD must never be searched, but expansion succeeded:\n"
               ^ expanded)
          | exception Preprocessor.CopyFileNotFound _ -> ()))))

let suite =
  "EP-CABOL COPY origin"
  >::: [ "collision-from-root-no-include" >:: test_collision_from_root_no_include;
         "containing-dir-first" >:: test_containing_dir_first;
         "cwd-never-searched" >:: test_cwd_never_searched ]

let () = run_test_tt_main suite
