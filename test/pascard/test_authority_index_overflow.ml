(* Authority-index overflow: refuse without calling [Z.to_int] on a
   non-fitting [Z.t] (no [Z.Overflow]). True int boundaries are
   [max_int+1] / [min_int-1]; huge literals are additional probes.

   Lane 88 r22: the older-route spelling
   ([program X; params Context / purpose minting /
   require Context.Tx.AuthoritySpent(...)]) retires at the product route
   with located 1:1 [PASC-SURFACE-RETIRED] and no artifact. The locked
   twin keeps the refusal: [PASC-EP-E008] naming the authority-index
   law (flat [PASC-P5-E010] → locked [PASC-EP-E008]). *)

open OUnit2

let authority_txid_hex = String.make 64 '1'

let z_to_decimal z = Z.to_string z

let max_int_plus_one = z_to_decimal (Z.succ (Z.of_int max_int))
let min_int_minus_one = z_to_decimal (Z.pred (Z.of_int min_int))
let huge_positive = "999999999999999999999999999999999999"
let huge_negative = "-999999999999999999999999999999999999"

(* Locked twin: MintingScript cast + quoted 64-hex TxId. The overflow
   index sits on line 10. *)
let authority_program index =
  Printf.sprintf
    {|program AuthorityIndexOverflow;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  MintScript: PlutusV3.MintingScript;
begin
  MintScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, "%s", %s));
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|}
    authority_txid_hex index

(* Older-route spelling: retired (FAM-1). Kept as the retire-pin
   subject. *)
let retired_authority_program index =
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

(** 1-based start/end columns of the index token on line 10. *)
let index_span_for index_lexeme =
  let prefix =
    Printf.sprintf "  require(AuthoritySpent(ctx.TxInfo, \"%s\", "
      authority_txid_hex
  in
  let start_col = String.length prefix + 1 in
  (* Lexeme end is one past the last character (Lexing.lexeme_end_p). *)
  let end_col = start_col + String.length index_lexeme in
  (10, start_col, 10, end_col)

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

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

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

(* Flat PASC-P5-E010 → locked PASC-EP-E008 (measured via the product
   CLI before conversion). *)
let overflow_code = "PASC-EP-E008"

let assert_no_overflow_compile ~label ~index =
  let start_line, start_col, end_line, end_col = index_span_for index in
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
  assert_equal ~msg:(label ^ ": code") overflow_code
    diag.Cabol_backend.Diagnostic.code;
  (match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": missing primary span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": start line") start_line
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": start column") start_col
        loc.Cabol_backend.Diagnostic.col_start;
      assert_equal ~msg:(label ^ ": end line") end_line
        loc.Cabol_backend.Diagnostic.line_end;
      assert_equal ~msg:(label ^ ": end column") end_col
        loc.Cabol_backend.Diagnostic.col_end);
  (* Non-negative overflow names the authority-index law; a leading '-'
     is not an index operand on the locked route, so negatives refuse
     with the operand-shape message at the same code and span. *)
  let positive =
    String.length index = 0 || index.[0] <> '-'
  in
  if positive then
    assert_bool (label ^ ": message mentions authority index")
      (let m = diag.Cabol_backend.Diagnostic.message in
       let n = String.length "authority index" in
       let rec loop i =
         i + n <= String.length m
         && (String.sub m i n = "authority index" || loop (i + 1))
       in
       loop 0)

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
      assert_bool
        (label ^ ": stderr carries " ^ overflow_code)
        (contains stderr overflow_code))

(* Lane 88 r22: the older-route spelling is non-locked, so the product
   route retires it with the single located 1:1 [PASC-SURFACE-RETIRED]
   naming the locked form (was precise PASC-P5-E010 at 5:105 while
   disarmed) — no artifact, never the precise diagnostic. *)
let assert_cli_retired_overflow ~label ~index =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the lane suite builds this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let dir = Filename.temp_file "auth_idx_ret_" "" in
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
      write_file path (retired_authority_program index);
      let code, stdout, stderr = run_cli [ "compile"; path; "-o"; uplc ] in
      assert_equal ~msg:(label ^ ": exit") 1 code;
      assert_equal ~msg:(label ^ ": empty success stdout") "" stdout;
      assert_bool (label ^ ": no UPLC artifact") (not (Sys.file_exists uplc));
      assert_bool (label ^ ": no map artifact")
        (not (Sys.file_exists (uplc ^ ".map")));
      assert_bool (label ^ ": stderr carries [PASC-SURFACE-RETIRED]")
        (contains stderr "[PASC-SURFACE-RETIRED]");
      assert_bool (label ^ ": located at 1:1") (contains stderr ":1:1:");
      assert_bool (label ^ ": names the locked surface")
        (contains stderr "locked surface"))

let test_boundary_max_int_plus_one_api _ =
  assert_no_overflow_compile ~label:"max_int+1 api" ~index:max_int_plus_one

let test_boundary_min_int_minus_one_api _ =
  assert_no_overflow_compile ~label:"min_int-1 api" ~index:min_int_minus_one

let test_huge_positive_api _ =
  assert_no_overflow_compile ~label:"huge +index api" ~index:huge_positive

let test_huge_negative_api _ =
  assert_no_overflow_compile ~label:"huge -index api" ~index:huge_negative

let test_boundary_max_int_plus_one_cli _ =
  assert_cli_refusal ~label:"max_int+1 cli" ~index:max_int_plus_one

let test_boundary_min_int_minus_one_cli _ =
  assert_cli_refusal ~label:"min_int-1 cli" ~index:min_int_minus_one

let test_older_route_retired _ =
  assert_cli_retired_overflow ~label:"max_int+1 older route" ~index:max_int_plus_one;
  assert_cli_retired_overflow ~label:"huge +index older route" ~index:huge_positive

let suite =
  "pascard-authority-index-overflow"
  >::: [
         "boundary max_int+1 API" >:: test_boundary_max_int_plus_one_api;
         "boundary min_int-1 API" >:: test_boundary_min_int_minus_one_api;
         "huge positive index API" >:: test_huge_positive_api;
         "huge negative index API" >:: test_huge_negative_api;
         "boundary max_int+1 CLI" >:: test_boundary_max_int_plus_one_cli;
         "boundary min_int-1 CLI" >:: test_boundary_min_int_minus_one_cli;
         "older route overflows retire at 1:1"
         >:: test_older_route_retired;
       ]

let () = run_test_tt_main suite
