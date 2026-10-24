open Cabol_parser
(** Test program for the parser interface.

    TEST-3 (defects batch): this used to print every outcome and exit 0
    even when parsing failed, and the string case named CONTRACT-ID
    StringTest and a reject reason without asserting either. It now
    checks what it names and exits nonzero on any failure:
    + [test_string] asserts the contract id, the paragraph names and
      the REJECT reason of the baked-in source, and asserts that a
      garbage source parses to [Error];
    + [test_file] asserts each given (or default fixture) file parses
      AND validates;
    + the process exits 1 when any check fails, 0 otherwise, so the
      runtest rules in test/dune gate on it.
    Two latent bugs surfaced while wiring the checks: the trailing
    exit-code test sat inside the [else] branch (dangling-else
    sequencing), so file-argument runs never reported failures; and
    the baked-in source had gone stale — the grammar needs a
    CONFIGURATION SECTION, and the two-word REJECT TRANSACTION never
    lexed (the token is REJECT-TRANSACTION; the live idiom is
    REJECT BECAUSE) — so the positive case always failed silently.
    Both are fixed here. *)

open Cabol_common.Ast

let failures = ref 0

let fail fmt =
  Printf.ksprintf
    (fun s ->
      Printf.printf "✗ %s\n" s;
      incr failures)
    fmt

let test_file filename =
  Printf.printf "=== Testing %s ===\n" filename;

  match Parse.parse_and_validate_file filename with
  | Ok program ->
      Printf.printf "✓ Successfully parsed and validated\n";

      (* Print metadata *)
      let meta = Parse.get_metadata program in
      Printf.printf "Contract: %s\n" meta.name;
      Option.iter (Printf.printf "Author: %s\n") meta.author;
      Option.iter (Printf.printf "Version: %s\n") meta.version;
      Option.iter (Printf.printf "Date: %s\n") meta.date;

      (* Print identifiers *)
      let ids = Parse.collect_identifiers program in
      if ids <> [] then
        Printf.printf "Identifiers: %s\n" (String.concat ", " ids);

      (* Use pretty printer *)
      Parse.pp_program Format.std_formatter program;
      Printf.printf "\n"
  | Error err ->
      Parse.print_error err;
      fail "parsing %s failed" filename

let paragraph_names program =
  List.map
    (fun para -> para.node.name)
    program.procedure.node.paragraphs

let reject_reasons program =
  List.concat_map
    (fun para ->
      List.concat_map
        (fun sentence ->
          List.filter_map
            (fun stmt ->
              match stmt.node with
              | RejectStmt reason -> Some reason
              | RejectTransactionStmt { reject_reason; _ } ->
                  Some reject_reason
              | _ -> None)
            sentence)
        para.node.sentences)
    program.procedure.node.paragraphs

let test_string () =
  Printf.printf "=== Testing string parsing ===\n";

  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. StringTest.
AUTHOR. "CABOL-TEST-SUITE".
DATE-WRITTEN. "2025-11-10".

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.

PROCEDURE DIVISION.
TEST-PARA.
    REJECT BECAUSE "Test rejection".
END CONTRACT StringTest.
|}
  in

  (match Parse.parse_string ~filename:"<test>" source with
  | Ok program ->
      Printf.printf "✓ Successfully parsed from string\n";
      Parse.pp_program Format.std_formatter program;
      let contract_id = program.identification.node.contract_id in
      if contract_id <> "StringTest" then
        fail "expected CONTRACT-ID StringTest, got %s" contract_id;
      let paragraphs = paragraph_names program in
      if paragraphs <> [ "TEST-PARA" ] then
        fail "expected paragraphs [TEST-PARA], got [%s]"
          (String.concat "; " paragraphs);
      if not (List.mem (Some "Test rejection") (reject_reasons program))
      then fail "expected REJECT BECAUSE \"Test rejection\"";
      Printf.printf "\n"
  | Error err ->
      Parse.print_error err;
      fail "string parsing failed");
  (* A garbage source must parse to Error, not Ok. *)
  (match Parse.parse_string ~filename:"<negative>" "HELLO WORLD @@@\n" with
  | Ok _ -> fail "garbage source parsed to Ok, expected Error"
  | Error _ -> Printf.printf "✓ Garbage source correctly rejected\n")

let () =
  (* Test string parsing *)
  test_string ();
  Printf.printf "\n";

  (* Test file parsing *)
  (if Array.length Sys.argv > 1 then
     for i = 1 to Array.length Sys.argv - 1 do
       test_file Sys.argv.(i)
     done
   else
    (* Default test files *)
    let test_files =
      [
        "test/contracts/tiny.cabol";
        "test/contracts/minimal.cabol";
        "test/contracts/simple.cabol";
      ]
    in
    List.iter test_file test_files);
  if !failures > 0 then (
    Printf.eprintf "%d check(s) failed\n" !failures;
    exit 1)
