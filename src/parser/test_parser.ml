open Cabol_parser
(** Test program for the parser *)

open Cabol_common.Ast

(** TEST-3 (defects batch): the channel closes on every path
    ([Fun.protect]: the old shape leaked it when [open_in] succeeded but
    [Lexer.from_channel] raised, or when the parse raised outside the
    three converted arms). Exit codes are unchanged and gated by the
    runtest rules in test/dune: 0 on success, 1 on any failure. (The
    exits below run while the process dies, so the stranded-channel
    case cannot leak past them; every other path closes via [finally].)
    Contract-id/paragraph expectations for known inputs live in the
    OUnit suite (e.g. test/reg_C06_copy_diagnostics.ml). *)
let test_parser filename =
  let channel = open_in filename in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () ->
      let lexbuf = Lexer.from_channel filename channel in

      try
        let program = Parser.program Lexer.next_token lexbuf in

        (* Print basic info about the parsed program *)
        Printf.printf "Successfully parsed: %s\n" filename;
        Printf.printf "Contract ID: %s\n"
          program.identification.node.contract_id;
        Printf.printf "Number of paragraphs: %d\n"
          (List.length program.procedure.node.paragraphs);

        (* Print paragraph names *)
        List.iter
          (fun para -> Printf.printf "  - Paragraph: %s\n" para.node.name)
          program.procedure.node.paragraphs
      with
      | Lexer.LexError (msg, pos) ->
          (* D4: printed columns are 1-based. *)
          Printf.eprintf "%s:%d:%d: Lexical error: %s\n" pos.Lexing.pos_fname
            pos.Lexing.pos_lnum
            (pos.Lexing.pos_cnum - pos.Lexing.pos_bol + 1)
            msg;
          exit 1
      | Parser.Error ->
          let pos = lexbuf.Lexing.lex_curr_p in
          Printf.eprintf "%s:%d:%d: Parse error\n" pos.Lexing.pos_fname
            pos.Lexing.pos_lnum
            (pos.Lexing.pos_cnum - pos.Lexing.pos_bol + 1);
          exit 1
      | e ->
          Printf.eprintf "Unexpected error: %s\n" (Printexc.to_string e);
          exit 1)

let () =
  if Array.length Sys.argv <> 2 then (
    Printf.eprintf "Usage: %s <filename>\n" Sys.argv.(0);
    exit 1);
  test_parser Sys.argv.(1)
