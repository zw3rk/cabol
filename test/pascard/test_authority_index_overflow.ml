(* Authority-index overflow: record PASC-P5-E010 and refuse without calling
   [Z.to_int] on a non-fitting [Z.t] (no [Z.Overflow]). Oversized positive and
   negative boundaries. *)

open OUnit2

let authority_txid_hex = String.make 64 '1'

let oversized_positive_index = "999999999999999999999999999999999999"
let oversized_negative_index = "-999999999999999999999999999999999999"

let authority_program index =
  Printf.sprintf
    {|program AuthorityIndexOverflow;
params Context
purpose minting
begin
  require Context.Tx.AuthoritySpent("%s", %s);
  require Context.Tx.MintsExactlyOne();
  accept
end.|}
    authority_txid_hex index

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let pascard_exe =
  Filename.concat project_root "_build/default/src/pascard/pascard_main.exe"

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let data = really_input_string ic len in
  close_in ic;
  data

let run_cli args =
  let stdout_path = Filename.temp_file "pascard_stdout_" ".txt" in
  let stderr_path = Filename.temp_file "pascard_stderr_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let stdout_fd = Unix.openfile stdout_path [ Unix.O_WRONLY ] 0o600 in
      let stderr_fd = Unix.openfile stderr_path [ Unix.O_WRONLY ] 0o600 in
      Fun.protect
        ~finally:(fun () ->
          Unix.close stdout_fd;
          Unix.close stderr_fd)
        (fun () ->
          let pid =
            Unix.create_process pascard_exe
              (Array.of_list (pascard_exe :: args))
              Unix.stdin stdout_fd stderr_fd
          in
          let _, status = Unix.waitpid [] pid in
          let code =
            match status with
            | Unix.WEXITED n -> n
            | Unix.WSIGNALED n -> 128 + n
            | Unix.WSTOPPED n -> 128 + n
          in
          (code, read_file stdout_path, read_file stderr_path)))

let assert_no_overflow_compile ~label ~index ~expect_line ~expect_column =
  let src = authority_program index in
  let out =
    try Cabol_pascard.Pascard.compile_source src
    with Z.Overflow ->
      assert_failure (label ^ ": raised Z.Overflow (must stop before Z.to_int)")
  in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one error") 1 (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": code") "PASC-P5-E010" diag.Cabol_backend.Diagnostic.code;
  (match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": missing primary span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") expect_line
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": column") expect_column
        loc.Cabol_backend.Diagnostic.col_start);
  assert_bool (label ^ ": message mentions authority index")
    (let m = diag.Cabol_backend.Diagnostic.message in
     let n = String.length "authority index" in
     let rec loop i =
       i + n <= String.length m
       && (String.sub m i n = "authority index" || loop (i + 1))
     in
     loop 0)

let assert_cli_refusal ~label ~index =
  skip_if (not (Sys.file_exists pascard_exe)) "pascard_main.exe not built";
  let dir = Filename.temp_file "auth_idx_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let path = Filename.concat dir "overflow.pascard" in
  let uplc = Filename.concat dir "overflow.uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ path; uplc; uplc ^ ".map" ];
      try Unix.rmdir dir with _ -> ())
    (fun () ->
      write_file path (authority_program index);
      let code, stdout, stderr = run_cli [ "compile"; path; "-o"; uplc ] in
      assert_equal ~msg:(label ^ ": exit") 1 code;
      assert_equal ~msg:(label ^ ": empty success stdout") "" stdout;
      assert_bool (label ^ ": no UPLC artifact") (not (Sys.file_exists uplc));
      assert_bool (label ^ ": stderr carries PASC-P5-E010")
        (let n = String.length "PASC-P5-E010" in
         let rec loop i =
           i + n <= String.length stderr
           && (String.sub stderr i n = "PASC-P5-E010" || loop (i + 1))
         in
         loop 0))

(* Index token starts after AuthoritySpent("<64hex>",␠ — line 5 in the
   template (1-based). Column of the first character of the oversized literal. *)
let index_line = 5
let positive_index_column = 105
let negative_index_column = 105

let test_oversized_positive_api _ =
  assert_no_overflow_compile ~label:"oversized +index api"
    ~index:oversized_positive_index ~expect_line:index_line
    ~expect_column:positive_index_column

let test_oversized_negative_api _ =
  assert_no_overflow_compile ~label:"oversized -index api"
    ~index:oversized_negative_index ~expect_line:index_line
    ~expect_column:negative_index_column

let test_oversized_positive_cli _ =
  assert_cli_refusal ~label:"oversized +index cli" ~index:oversized_positive_index

let test_oversized_negative_cli _ =
  assert_cli_refusal ~label:"oversized -index cli" ~index:oversized_negative_index

let suite =
  "pascard-authority-index-overflow"
  >::: [
         "oversized positive index API" >:: test_oversized_positive_api;
         "oversized negative index API" >:: test_oversized_negative_api;
         "oversized positive index CLI" >:: test_oversized_positive_cli;
         "oversized negative index CLI" >:: test_oversized_negative_cli;
       ]

let () = run_test_tt_main suite
