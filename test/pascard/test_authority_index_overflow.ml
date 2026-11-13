(* Authority-index overflow, on the FAM-1 forward route (the minting
   AuthoritySpent position retired with the canonical route).

   The old rule recorded PASC-P5-E010 and refused without calling
   [Z.to_int] on a non-fitting [Z.t] (no [Z.Overflow]). On locked,
   integer literals are arbitrary precision: huge positives compile
   exactly (no overflow fault exists), and unary minus is not a value
   operand (located PASC-EP-E008, never an exception). The retired
   minting shells retire at the product route. *)

open OUnit2

let authority_txid_hex = String.make 64 '1'

let z_to_decimal z = Z.to_string z

let max_int_plus_one = z_to_decimal (Z.succ (Z.of_int max_int))
let min_int_minus_one = z_to_decimal (Z.pred (Z.of_int min_int))
let huge_positive = "999999999999999999999999999999999999"
let huge_negative = "-999999999999999999999999999999999999"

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

(* Locked integer shell: the require sits on line 13. *)
let locked_int_program requirement =
  Printf.sprintf
    {|program LockedIntProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(%s);
  accept
end.|}
    requirement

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

let errors_of out =
  List.filter
    (fun (d : Cabol_backend.Diagnostic.t) ->
      d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
    out.Cabol_backend.Compile.diagnostics

let assert_retired ~label src =
  let out =
    try Cabol_pascard.Pascard.compile_source src
    with Z.Overflow ->
      assert_failure (label ^ ": raised Z.Overflow (must never escape)")
  in
  assert_equal ~msg:(label ^ ": retired artifacts=None") None
    out.Cabol_backend.Compile.artifacts;
  let errors = errors_of out in
  assert_equal ~msg:(label ^ ": exactly one retire error") 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": retire code") "PASC-SURFACE-RETIRED"
    diag.Cabol_backend.Diagnostic.code;
  match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retire diagnostic has no span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": retire line") 1
        loc.Cabol_backend.Diagnostic.line_start

(* Locked huge positives are exact: no overflow fault can arise. *)
let assert_locked_huge_compiles ~label requirement =
  let out =
    try Cabol_pascard.Pascard.compile_source (locked_int_program requirement)
    with Z.Overflow ->
      assert_failure (label ^ ": raised Z.Overflow (must never escape)")
  in
  assert_bool (label ^ ": no error diagnostics")
    (not
       (Cabol_backend.Diagnostic.has_error
          out.Cabol_backend.Compile.diagnostics));
  assert_bool (label ^ ": artifact present")
    (out.Cabol_backend.Compile.artifacts <> None)

(* Locked unary minus is not a value operand: located refusal, no exception. *)
let assert_locked_negative_refuses ~label requirement =
  let out =
    try Cabol_pascard.Pascard.compile_source (locked_int_program requirement)
    with Z.Overflow ->
      assert_failure (label ^ ": raised Z.Overflow (must never escape)")
  in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = errors_of out in
  assert_equal ~msg:(label ^ ": exactly one error") 1 (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": code") "PASC-EP-E008"
    diag.Cabol_backend.Diagnostic.code;
  match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": E008 has no span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") 13
        loc.Cabol_backend.Diagnostic.line_start

let assert_cli_refusal ~label ~index =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the lane suite builds this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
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
      assert_bool (label ^ ": stderr carries PASC-SURFACE-RETIRED")
        (let n = String.length "PASC-SURFACE-RETIRED" in
         let rec loop i =
           i + n <= String.length stderr
           && (String.sub stderr i n = "PASC-SURFACE-RETIRED" || loop (i + 1))
         in
         loop 0))

let test_boundary_max_int_plus_one_api _ =
  assert_retired ~label:"max_int+1 api" (authority_program max_int_plus_one)

let test_boundary_min_int_minus_one_api _ =
  assert_retired ~label:"min_int-1 api" (authority_program min_int_minus_one)

let test_huge_positive_api _ =
  assert_locked_huge_compiles ~label:"huge +index api"
    ("1 = " ^ huge_positive)

let test_huge_negative_api _ =
  assert_locked_negative_refuses ~label:"huge -index api"
    ("-1 = " ^ huge_negative)

let test_boundary_max_int_plus_one_cli _ =
  assert_cli_refusal ~label:"max_int+1 cli" ~index:max_int_plus_one

let test_boundary_min_int_minus_one_cli _ =
  assert_cli_refusal ~label:"min_int-1 cli" ~index:min_int_minus_one

let suite =
  "pascard-authority-index-overflow"
  >::: [
         "retired max_int+1 API" >:: test_boundary_max_int_plus_one_api;
         "retired min_int-1 API" >:: test_boundary_min_int_minus_one_api;
         "locked huge positive index API" >:: test_huge_positive_api;
         "locked huge negative index API" >:: test_huge_negative_api;
         "retired max_int+1 CLI" >:: test_boundary_max_int_plus_one_cli;
         "retired min_int-1 CLI" >:: test_boundary_min_int_minus_one_cli;
       ]

let () = run_test_tt_main suite
