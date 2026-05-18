(** Smoke test: [actions_for_document] surfaces the END-CONTRACT
    quick fix when the names don't match, and returns [None]
    otherwise. *)

open Lsp.Types

let mk_uri path = DocumentUri.t_of_yojson (`String ("file:///" ^ path))

let dummy_range =
  Range.create
    ~start:(Position.create ~line:0 ~character:0)
    ~end_:(Position.create ~line:0 ~character:0)

let () =
  let test name text =
    let uri = mk_uri name in
    match Cabol_parser.Parse.parse_string ~filename:name text with
    | Error err ->
      Printf.printf "%s: parse error %s:%d:%d %s\n"
        name err.filename err.line err.column err.message
    | Ok prog ->
      let actions =
        Cabol_lsp.Lsp_code_actions.actions_for_document
          ~uri ~text ~range:dummy_range ~diagnostics:[] (Some prog)
      in
      match actions with
      | None -> Printf.printf "%s: no actions\n" name
      | Some acts ->
        Printf.printf "%s: %d action(s)\n" name (List.length acts);
        List.iter (fun a ->
          match a with
          | `CodeAction ca ->
            Printf.printf "  - %s\n" ca.CodeAction.title
          | `Command _ -> ()
        ) acts
  in
  let well_formed =
    "       IDENTIFICATION DIVISION.\n\
    \       CONTRACT-ID. FOO.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
    \       LINKAGE SECTION.\n\
    \       01 D-CONTEXT.\n\
    \          05 FILLER PIC X(1).\n\
    \       PROCEDURE DIVISION.\n\
    \       MAIN.\n\
    \           ACCEPT.\n\n\
    \       END CONTRACT FOO.\n"
  in
  let mismatched =
    "       IDENTIFICATION DIVISION.\n\
    \       CONTRACT-ID. FOO.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
    \       LINKAGE SECTION.\n\
    \       01 D-CONTEXT.\n\
    \          05 FILLER PIC X(1).\n\
    \       PROCEDURE DIVISION.\n\
    \       MAIN.\n\
    \           ACCEPT.\n\n\
    \       END CONTRACT BAR.\n"
  in
  test "well-formed (FOO/FOO)" well_formed;
  test "mismatched (FOO/BAR)" mismatched;

  (* Scope-terminator fix: parse fails with "Unexpected end of
     input ... Missing END-IF, END-EVALUATE, or END-PERFORM". The
     code-action helper consumes the diagnostic text directly, so
     we synthesize one here. *)
  let canned_diag : Lsp.Types.Diagnostic.t =
    Lsp.Types.Diagnostic.create
      ~range:dummy_range
      ~severity:Lsp.Types.DiagnosticSeverity.Error
      ~source:"cabol"
      ~message:"Unexpected end of input\n\nPossible issues:\n  - Incomplete statement\n  - Missing END-IF, END-EVALUATE, or END-PERFORM\n  - Missing END CONTRACT statement"
      ()
  in
  let actions =
    Cabol_lsp.Lsp_code_actions.actions_for_document
      ~uri:(mk_uri "test.cabol")
      ~text:"       PROCEDURE DIVISION.\n       MAIN.\n           IF X = 1\n\n       END CONTRACT FOO.\n"
      ~range:dummy_range
      ~diagnostics:[canned_diag]
      None
  in
  (match actions with
   | None ->
     Printf.printf "scope-terminator (parse failed): no actions ✗\n"
   | Some acts ->
     Printf.printf "scope-terminator (parse failed): %d action(s)\n"
       (List.length acts);
     List.iter (fun a ->
       match a with
       | `CodeAction ca ->
         Printf.printf "  - %s\n" ca.Lsp.Types.CodeAction.title
       | `Command _ -> ()
     ) acts)
