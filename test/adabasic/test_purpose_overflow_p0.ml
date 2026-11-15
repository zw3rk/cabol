(** OX purpose / PosixTime-width P0 — the LD-A2 check owns the E2402
    (empty MINTING ACCEPT) and E2403 (out-of-int PosixTime literal)
    refusals: check fails with the located code, compile surfaces the
    check diagnostic, without host overflow or value substitution. GEN-7
    purpose-gated empty ACCEPT on CERTIFYING / REWARDING / VOTING /
    PROPOSING compiles; Spending empty ACCEPT remains the structural
    accept. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let compile_cli ~filename source =
  Adabasic_canonical_cli.compile_source ~filename source

let compile_surface source = Surface.parse_and_compile source

let e2402_inner = "ABAS-E2402"
let e2402_message = "checked validator purpose has no supported AdaBasic lowering"
let e2403_inner = "ABAS-E2403"
let e2403_message = "integer literal outside the finite backend range"

let spending_ctx ?(signatories = []) ?(lower = 0) () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~validity_lower:lower ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value [])
    ~input_refs:[]
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = String.make 28 '\x00';
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let accept_source ~name ~purpose =
  Printf.sprintf
    {|CONTRACT %s
TARGET Cardano.PlutusV3
VALIDATOR Main %s
ACCEPT
END VALIDATOR
END CONTRACT
|}
    name purpose

let validity_source ~name ~deadline =
  Printf.sprintf
    {|CONTRACT %s
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
PARAMETER TxValidityLower AS PosixTime
REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, %s)
ACCEPT
END VALIDATOR
END CONTRACT
|}
    name deadline

let checked_contract ~filename source =
  match Adabasic_canonical_cli.check_source ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: check failed: %s" filename
           (Syntax.error_to_string error))

let sole_validator (contract : Basic_core.contract) =
  match contract.validators with
  | [ validator ] -> validator
  | _ -> assert_failure "expected exactly one checked validator"

let deadline_literal_span (contract : Basic_core.contract) =
  let validator = sole_validator contract in
  let rec find_time (expression : Basic_core.expr) =
    match expression.node with
    | Basic_core.Time _ -> Some expression.span
    | Basic_core.Validity_starts_at_or_after { deadline; _ } -> find_time deadline
    | Basic_core.Parenthesized inner -> find_time inner
    | _ -> None
  in
  match validator.body with
  | { node = Basic_core.Require expression; _ } :: _ -> (
      match find_time expression with
      | Some span -> span
      | None -> assert_failure "expected PosixTime literal in REQUIRE")
  | _ -> assert_failure "expected REQUIRE as first validator statement"

(* Lane 89 r2 B3: LD-A2 parity — check refuses what compile refuses, so
   there is no checked contract for these shapes. Assert the check error
   itself (code, start position, message), then that compile surfaces the
   very same diagnostic (check runs first). *)
let check_refusal ~label ~filename source =
  match Adabasic_canonical_cli.check_source ~filename source with
  | Ok _ -> assert_failure (label ^ ": check must refuse")
  | Error error -> error

let assert_check_refusal ~label ~code ~line ~column ~message error =
  assert_equal ~msg:(label ^ ": code") code error.Syntax.code;
  assert_equal ~msg:(label ^ ": line") line error.Syntax.span.start.line;
  assert_equal ~msg:(label ^ ": column") column
    error.Syntax.span.start.column;
  assert_bool
    (label ^ ": message")
    (includes error.Syntax.message message)

let assert_compile_surfaces_refusal ~label ~code ~line ~column ~message out =
  assert_bool (label ^ ": no artifacts") (out.Compile.artifacts = None);
  match out.diagnostics with
  | [ d ] ->
      assert_equal ~msg:(label ^ ": code") code d.code;
      assert_bool (label ^ ": message") (includes d.message message);
      (match d.primary with
      | Some loc ->
          assert_equal ~msg:(label ^ ": line") line loc.Diagnostic.line_start;
          assert_equal ~msg:(label ^ ": column") column loc.Diagnostic.col_start
      | None -> assert_failure (label ^ ": expected primary location"))
  | _ -> assert_failure (label ^ ": expected one diagnostic")

let assert_exact_e2402 ~label ~filename source =
  let error = check_refusal ~label ~filename source in
  assert_check_refusal ~label ~code:e2402_inner ~line:3 ~column:1
    ~message:e2402_message error;
  let out = compile_cli ~filename source in
  assert_compile_surfaces_refusal ~label ~code:e2402_inner ~line:3 ~column:1
    ~message:e2402_message out

let assert_exact_e2403 ~label ~filename ~line ~column source =
  let error = check_refusal ~label ~filename source in
  assert_check_refusal ~label ~code:e2403_inner ~line ~column
    ~message:e2403_message error;
  let out = compile_cli ~filename source in
  assert_compile_surfaces_refusal ~label ~code:e2403_inner ~line ~column
    ~message:e2403_message out

(* —— Six declared purposes —— *)

let purposes =
  [ "SPENDING"; "MINTING"; "CERTIFYING"; "REWARDING"; "VOTING"; "PROPOSING" ]

let unsupported_purposes = [ "MINTING" ]

let purpose_gated_accept_purposes =
  [ "CERTIFYING"; "REWARDING"; "VOTING"; "PROPOSING" ]

let test_spending_accept_compiles_and_gates_purpose _ =
  let src = accept_source ~name:"PurposeAccept" ~purpose:"SPENDING" in
  let out = compile_cli ~filename:"purpose-spending.abas" src in
  let arts =
    match out.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          ("SPENDING ACCEPT must compile: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  in
  assert_bool "Spending context accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "Minting context rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts (minting_ctx ())))

let test_unsupported_purpose_e2402 purpose =
  purpose >:: fun _ ->
    let src = accept_source ~name:"PurposeAccept" ~purpose in
    assert_exact_e2402
      ~label:(purpose ^ " ACCEPT")
      ~filename:("purpose-" ^ String.lowercase_ascii purpose ^ ".abas")
      src

let test_minting_e2402_via_surface _ =
  let src = accept_source ~name:"PurposeAccept" ~purpose:"MINTING" in
  let error =
    check_refusal ~label:"surface MINTING ACCEPT" ~filename:"<input>" src
  in
  assert_check_refusal ~label:"surface MINTING ACCEPT" ~code:e2402_inner
    ~line:3 ~column:1 ~message:e2402_message error;
  let out = compile_surface src in
  assert_compile_surfaces_refusal ~label:"surface MINTING ACCEPT"
    ~code:e2402_inner ~line:3 ~column:1 ~message:e2402_message out

let test_all_six_purposes_are_checked_source_owned _ =
  List.iter
    (fun purpose ->
      let src = accept_source ~name:"PurposeAccept" ~purpose in
      let filename = "purpose-check-" ^ purpose ^ ".abas" in
      match purpose with
      | "MINTING" ->
          (* Lane 89 r2 B3: MINTING ACCEPT is check-owned now — the
             refusal carries the located validator span. *)
          assert_exact_e2402 ~label:(purpose ^ " owned refusal") ~filename src
      | _ ->
          let contract = checked_contract ~filename src in
          let validator = sole_validator contract in
          assert_equal ~msg:(purpose ^ " keeps a located validator span") true
            (validator.span.start.line > 0);
          let out = compile_cli ~filename src in
          assert_bool (purpose ^ " compiles") (Option.is_some out.artifacts))
    purposes

let test_purpose_gated_accept_compiles purpose =
  purpose >:: fun _ ->
    let src = accept_source ~name:"PurposeAccept" ~purpose in
    let filename = "purpose-" ^ String.lowercase_ascii purpose ^ ".abas" in
    let out = compile_cli ~filename src in
    match out.artifacts with
    | Some _ -> ()
    | None ->
        assert_failure
          (purpose ^ " ACCEPT must compile: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))

(* —— PosixTime width —— *)

let z_of_int = Z.of_int
let min_int_z = z_of_int min_int
let max_int_z = z_of_int max_int
let min_int_minus_one = Z.pred min_int_z
let max_int_plus_one = Z.succ max_int_z
let huge_positive = Z.pow (Z.of_int 10) 40
let huge_negative = Z.neg huge_positive

let test_boundary_int_compiles_without_substitution bound label =
  label >:: fun _ ->
    let literal = Z.to_string bound in
    let src = validity_source ~name:"WidthBoundary" ~deadline:literal in
    let filename = "width-" ^ label ^ ".abas" in
    let contract = checked_contract ~filename src in
    let expected = deadline_literal_span contract in
    let out = compile_cli ~filename src in
    let arts =
      match out.artifacts with
      | Some a -> a
      | None ->
          assert_failure
            (label ^ " must compile: "
            ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
    in
    (* Retained boundary semantics: evaluate with validity_lower = bound.
       Never compare through host overflow of the literal. *)
    let lower =
      try Z.to_int bound
      with Z.Overflow -> assert_failure (label ^ ": bound must fit int")
    in
    assert_bool (label ^ " accepts at matching lower")
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (spending_ctx ~lower ())));
    if lower > min_int then
      assert_bool (label ^ " rejects below deadline")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts
              (spending_ctx ~lower:(lower - 1) ())));
    (* Literal span remains the checked Time span (no rewritten value site). *)
    assert_equal ~msg:(label ^ " keeps checked literal span") expected
      (deadline_literal_span (checked_contract ~filename src))

let test_overflow_literal_e2403 bound label =
  label >:: fun _ ->
    let src =
      validity_source ~name:"WidthOverflow" ~deadline:(Z.to_string bound)
    in
    assert_exact_e2403 ~label ~filename:("width-" ^ label ^ ".abas") ~line:5
      ~column:54 src

let test_overflow_via_surface _ =
  let src =
    validity_source ~name:"WidthOverflow"
      ~deadline:(Z.to_string max_int_plus_one)
  in
  let error =
    check_refusal ~label:"surface max_int+1" ~filename:"<input>" src
  in
  assert_check_refusal ~label:"surface max_int+1" ~code:e2403_inner ~line:5
    ~column:54 ~message:e2403_message error;
  let out = compile_surface src in
  assert_compile_surfaces_refusal ~label:"surface max_int+1" ~code:e2403_inner
    ~line:5 ~column:54 ~message:e2403_message out

(* —— Real CLI: PosixTime overflow keeps publish atomic and stdout empty —— *)

(** Prefer the dune-generated realpath build dep so [dune exec] from a clean
    archive builds and locates [adabasic_main.exe]; env remains an override. *)
let cli_path =
  match Sys.getenv_opt "ADABASIC_PURPOSE_OVERFLOW_CLI" with
  | Some path -> path
  | None ->
      let path = Ox_cli_path_overflow.path in
      if not (Sys.file_exists path) then
        failwith ("purpose-overflow: missing CLI build dep: " ^ path);
      path

let remove_noerr path = try Sys.remove path with Sys_error _ -> ()

let write_bytes path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents; flush channel)

let read_bytes path = In_channel.with_open_bin path In_channel.input_all

let close_fd_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let waitpid_nointr pid =
  let rec loop () =
    try Unix.waitpid [] pid with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  assert_bool ("adabasic CLI missing at " ^ cli_path) (Sys.file_exists cli_path);
  let stdout_path = Filename.temp_file "adabasic-purpose-overflow-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-purpose-overflow-" ".stderr" in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stdout_open = ref true in
  let stderr_open = ref true in
  let child = ref None in
  let cleanup () =
    if !stdout_open then (
      close_fd_noerr stdout_fd;
      stdout_open := false);
    if !stderr_open then (
      close_fd_noerr stderr_fd;
      stderr_open := false);
    remove_noerr stdout_path;
    remove_noerr stderr_path
  in
  try
    let argv = Array.of_list (cli_path :: args) in
    let pid = Unix.create_process cli_path argv Unix.stdin stdout_fd stderr_fd in
    child := Some pid;
    close_fd_noerr stdout_fd;
    stdout_open := false;
    close_fd_noerr stderr_fd;
    stderr_open := false;
    let _, status = waitpid_nointr pid in
    child := None;
    let result =
      (status_code status, read_bytes stdout_path, read_bytes stderr_path)
    in
    cleanup ();
    result
  with exn ->
    (match !child with
     | None -> ()
     | Some pid ->
         (try ignore (waitpid_nointr pid) with Unix.Unix_error _ -> ());
         child := None);
    cleanup ();
    raise exn

let with_directory f =
  let directory =
    let path = Filename.temp_file "adabasic-purpose-overflow-" ".directory" in
    remove_noerr path;
    Unix.mkdir path 0o700;
    path
  in
  let rec remove_tree path =
    if Sys.file_exists path then
      match (Unix.lstat path).Unix.st_kind with
      | Unix.S_DIR ->
          Array.iter
            (fun name -> remove_tree (Filename.concat path name))
            (Sys.readdir path);
          Unix.rmdir path
      | _ -> Sys.remove path
  in
  Fun.protect ~finally:(fun () -> remove_tree directory) (fun () -> f directory)

let path directory name = Filename.concat directory name

let is_suffix suffix value =
  let value_length = String.length value in
  let suffix_length = String.length suffix in
  value_length >= suffix_length
  && String.sub value (value_length - suffix_length) suffix_length = suffix

let assert_no_install_debris directory =
  let rec walk dir =
    Array.iter
      (fun name ->
        let full = Filename.concat dir name in
        match (Unix.lstat full).Unix.st_kind with
        | Unix.S_DIR -> walk full
        | _ ->
            assert_bool ("unexpected stage debris: " ^ full)
              (not (is_suffix ".stage" name && includes name "adabasic-contract"));
            assert_bool ("unexpected backup debris: " ^ full)
              (not
                 (is_suffix ".backup" name && includes name "adabasic-contract")))
      (Sys.readdir dir)
  in
  walk directory

(** Sibling names that successful [compile-contract] / flat emission may write.
    Overflow on the generic [compile] route must leave all of them absent. *)
let publication_siblings output =
  [ output;
    output ^ ".map";
    output ^ ".compact.uplc";
    output ^ ".flat";
    output ^ ".double-cbor.hex" ]

let assert_no_publication_siblings ~label output =
  List.iter
    (fun sibling ->
      assert_bool
        (Printf.sprintf "%s: sibling must be absent: %s" label sibling)
        (not (Sys.file_exists sibling)))
    (publication_siblings output)

let test_cli_overflow_atomic_stdout bound label =
  label >:: fun _ ->
    with_directory (fun directory ->
        let source = path directory (label ^ ".abas") in
        let output = path directory "OUT" in
        let map_path = output ^ ".map" in
        let src =
          validity_source ~name:"WidthOverflowCli"
            ~deadline:(Z.to_string bound)
        in
        write_bytes source src;
        write_bytes output "SENTINEL-OUT\n";
        write_bytes map_path "SENTINEL-MAP\n";
        let code, stdout, stderr =
          run_cli [ "compile"; source; "-o"; output; "--source-map" ]
        in
        assert_equal ~msg:(label ^ " exits 1") ~printer:string_of_int 1 code;
        assert_equal ~msg:(label ^ " stdout exactly empty")
          ~printer:(fun s -> String.escaped s) "" stdout;
        assert_bool (label ^ " stderr names ABAS-E2403")
          (includes stderr e2403_inner && includes stderr e2403_message);
        (* Lane 89 r2 B3: the check owns the refusal, so the CLI prints
           the plain check envelope (file:line:col) instead of the
           lowering JSON envelope. *)
        assert_bool (label ^ " stderr points at the literal")
          (includes stderr ":5:54: error:");
        assert_equal ~msg:(label ^ " OUT sentinel preserved")
          ~printer:(fun s -> s) "SENTINEL-OUT\n" (read_bytes output);
        assert_equal ~msg:(label ^ " OUT.map sentinel preserved")
          ~printer:(fun s -> s) "SENTINEL-MAP\n" (read_bytes map_path);
        assert_bool (label ^ " no compact sibling")
          (not (Sys.file_exists (output ^ ".compact.uplc")));
        assert_bool (label ^ " no flat sibling")
          (not (Sys.file_exists (output ^ ".flat")));
        assert_bool (label ^ " no double-CBOR sibling")
          (not (Sys.file_exists (output ^ ".double-cbor.hex")));
        assert_no_install_debris directory)

let test_cli_overflow_absent_output bound label =
  label >:: fun _ ->
    with_directory (fun directory ->
        let source = path directory (label ^ ".abas") in
        let output = path directory "OUT" in
        let src =
          validity_source ~name:"WidthOverflowCliAbsent"
            ~deadline:(Z.to_string bound)
        in
        write_bytes source src;
        assert_no_publication_siblings ~label:(label ^ " preflight") output;
        let code, stdout, stderr =
          run_cli [ "compile"; source; "-o"; output; "--source-map" ]
        in
        assert_equal ~msg:(label ^ " exits 1") ~printer:string_of_int 1 code;
        assert_equal ~msg:(label ^ " stdout exactly empty")
          ~printer:(fun s -> String.escaped s) "" stdout;
        assert_bool (label ^ " stderr names ABAS-E2403")
          (includes stderr e2403_inner && includes stderr e2403_message);
        (* Lane 89 r2 B3: the check owns the refusal, so the CLI prints
           the plain check envelope (file:line:col) instead of the
           lowering JSON envelope. *)
        assert_bool (label ^ " stderr points at the literal")
          (includes stderr ":5:54: error:");
        assert_no_publication_siblings ~label output;
        assert_no_install_debris directory)

let suite =
  "ox-purpose-overflow-p0"
  >::: [
         "SPENDING ACCEPT compiles and purpose-gates"
         >:: test_spending_accept_compiles_and_gates_purpose;
         "all six purposes are checked-source-owned"
         >:: test_all_six_purposes_are_checked_source_owned;
         "MINTING E2402 via Surface.parse_and_compile"
         >:: test_minting_e2402_via_surface;
       ]
      @ List.map test_unsupported_purpose_e2402 unsupported_purposes
      @ List.map test_purpose_gated_accept_compiles purpose_gated_accept_purposes
      @ [
          test_boundary_int_compiles_without_substitution min_int_z "min_int";
          test_boundary_int_compiles_without_substitution max_int_z "max_int";
          test_overflow_literal_e2403 min_int_minus_one "min_int-1";
          test_overflow_literal_e2403 max_int_plus_one "max_int+1";
          test_overflow_literal_e2403 huge_positive "huge-positive";
          test_overflow_literal_e2403 huge_negative "huge-negative";
          "max_int+1 E2403 via Surface.parse_and_compile"
          >:: test_overflow_via_surface;
          test_cli_overflow_atomic_stdout min_int_minus_one
            "cli-min_int-1-atomic";
          test_cli_overflow_atomic_stdout max_int_plus_one
            "cli-max_int+1-atomic";
          test_cli_overflow_atomic_stdout huge_positive
            "cli-huge-positive-atomic";
          test_cli_overflow_atomic_stdout huge_negative
            "cli-huge-negative-atomic";
          test_cli_overflow_absent_output min_int_minus_one
            "cli-min_int-1-absent-output";
          test_cli_overflow_absent_output max_int_plus_one
            "cli-max_int+1-absent-output";
          test_cli_overflow_absent_output huge_positive
            "cli-huge-positive-absent-output";
          test_cli_overflow_absent_output huge_negative
            "cli-huge-negative-absent-output";
        ]

let () = run_test_tt_main suite
