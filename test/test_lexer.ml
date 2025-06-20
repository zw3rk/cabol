open Cabol_parser

let test_line line =
  let lexbuf = Lexing.from_string line in
  Printf.printf "Lexing: %s\n" line;
  try
    let rec lex_all () =
      match Lexer.token lexbuf with
      | Parser.EOF -> []
      | token ->
          let token_str = 
            match token with
            | Parser.IDENTIFICATION -> "IDENTIFICATION"
            | Parser.DIVISION -> "DIVISION"
            | Parser.CONTRACT_ID -> "CONTRACT_ID"
            | Parser.ENVIRONMENT -> "ENVIRONMENT"
            | Parser.DATA -> "DATA"
            | Parser.PROCEDURE -> "PROCEDURE"
            | Parser.LINKAGE -> "LINKAGE"
            | Parser.SECTION -> "SECTION"
            | Parser.PIC -> "PIC"
            | Parser.OCCURS -> "OCCURS"
            | Parser.TIMES -> "TIMES"
            | Parser.IF -> "IF"
            | Parser.ELSE -> "ELSE"
            | Parser.END_IF -> "END_IF"
            | Parser.REJECT -> "REJECT"
            | Parser.TRANSACTION -> "TRANSACTION"
            | Parser.END -> "END"
            | Parser.CONTRACT -> "CONTRACT"
            | Parser.USAGE -> "USAGE"
            | Parser.IS -> "IS"
            | Parser.COMPUTATIONAL_5 -> "COMPUTATIONAL_5"
            | Parser.DOT -> "DOT"
            | Parser.LPAREN -> "LPAREN"
            | Parser.RPAREN -> "RPAREN"
            | Parser.LEVEL01 -> "LEVEL01"
            | Parser.LEVEL05 -> "LEVEL05"
            | Parser.LEVEL10 -> "LEVEL10"
            | Parser.DATUM_RECORD -> "DATUM_RECORD"
            | Parser.REDEEMER_RECORD -> "REDEEMER_RECORD"
            | Parser.SCRIPT_CONTEXT_RECORD -> "SCRIPT_CONTEXT_RECORD"
            | Parser.IDENTIFIER s -> Printf.sprintf "IDENTIFIER(%s)" s
            | Parser.INTEGER_LITERAL n -> Printf.sprintf "INTEGER(%d)" n
            | Parser.PICTURE_STRING s -> Printf.sprintf "PICTURE_STRING(%s)" s
            | Parser.STRING_LITERAL s -> Printf.sprintf "STRING_LITERAL(%s)" s
            | Parser.EOF -> "EOF"
            | _ -> Printf.sprintf "UNMATCHED_TOKEN"
          in
          token_str :: lex_all ()
    in
    let tokens = lex_all () in
    Printf.printf "  Tokens: %s\n\n" (String.concat " " tokens)
  with Lexer.LexError (msg, _) ->
    Printf.printf "  Lexer error: %s\n\n" msg

let () =
  (* Test the problematic lines *)
  test_line "01 REDEEMER-RECORD.";
  test_line "01 SCRIPT-CONTEXT-RECORD.";
  test_line "   05 AMOUNT PIC 9(18).";
  test_line "05 SCR-SIGNATORIES OCCURS 10 TIMES.";
  test_line "10 SCR-SIGNATORY-PKH   PIC X(56).";
  (* Test full linkage section *)
  Printf.printf "Testing full linkage section:\n";
  let linkage_text = "LINKAGE SECTION.\n01 DATUM-RECORD.\n01 REDEEMER-RECORD.\n01 SCRIPT-CONTEXT-RECORD.\n" in
  test_line linkage_text