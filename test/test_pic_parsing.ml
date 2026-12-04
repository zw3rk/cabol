open Cabol_parser

let test_pic_clause input expected_tokens =
  let lexbuf = Lexing.from_string input in
  let rec collect_tokens acc =
    match Lexer.next_token lexbuf with
    | Parser.EOF -> List.rev acc
    | tok -> collect_tokens (tok :: acc)
  in
  let tokens = collect_tokens [] in
  let token_strings = List.map Lexer.string_of_token tokens in
  Printf.printf "Input: %s\n" input;
  Printf.printf "Tokens: %s\n" (String.concat " " token_strings);
  Printf.printf "Expected: %s\n" (String.concat " " expected_tokens);
  let success = token_strings = expected_tokens in
  Printf.printf "Result: %s\n\n" (if success then "PASS" else "FAIL");
  success

let () =
  let tests = [
    (* Simple alphanumeric *)
    ("PIC X(10)", ["PIC"; "PICTURE(X(10))"]);
    ("PIC X(20)", ["PIC"; "PICTURE(X(20))"]);
    ("PIC A(5)", ["PIC"; "PICTURE(A(5))"]);
    
    (* Numeric patterns *)
    ("PIC 9(10)", ["PIC"; "PICTURE(9(10))"]);
    ("PIC 9(18)", ["PIC"; "PICTURE(9(18))"]);
    ("PIC S9(18)", ["PIC"; "PICTURE(S9(18))"]);
    ("PIC S9(5)V999", ["PIC"; "PICTURE(S9(5)V999)"]);
    
    (* Decimal patterns *)
    ("PIC 9(10)V99", ["PIC"; "PICTURE(9(10)V99)"]);
    ("PIC 9(5)V9(2)", ["PIC"; "PICTURE(9(5)V9(2))"]);
    
    (* Zero suppression *)
    ("PIC ZZZ9", ["PIC"; "PICTURE(ZZZ9)"]);
    
    (* Currency patterns *)
    ("PIC $$$,$$9.99", ["PIC"; "PICTURE($$$,$$9.99)"]);
    
    (* Sign patterns *)
    ("PIC -999", ["PIC"; "PICTURE(-999)"]);
    
    (* Mixed patterns *)
    ("PIC 999-99-9999", ["PIC"; "PICTURE(999-99-9999)"]);
    
    (* Complex decimal *)
    ("PIC 9999.99", ["PIC"; "PICTURE(9999.99)"]);
    
    (* With period terminator *)
    ("PIC X(10).", ["PIC"; "PICTURE(X(10))"; "."]);
    ("PIC 9(5).", ["PIC"; "PICTURE(9(5))"; "."]);
    
    (* With following clause *)
    ("PIC 9(10) VALUE ZERO", ["PIC"; "PICTURE(9(10))"; "VALUE"; "ZERO"]);
    ("PIC BOOLEAN VALUE TRUE", ["PIC"; "PICTURE(BOOLEAN)"; "VALUE"; "TRUE"]);
    ("PIC BOOLEAN VALUE FALSE", ["PIC"; "PICTURE(BOOLEAN)"; "VALUE"; "FALSE"]);
    ("PIC X(20) USAGE DISPLAY", ["PIC"; "PICTURE(X(20))"; "USAGE"; "DISPLAY"]);
    
    (* Edge cases *)
    ("PICTURE X(10)", ["PICTURE"; "PICTURE(X(10))"]);
    ("PICTURE 9(5)V99", ["PICTURE"; "PICTURE(9(5)V99)"]);
  ] in
  
  let passed = List.fold_left (fun acc (input, expected) ->
    if test_pic_clause input expected then acc + 1 else acc
  ) 0 tests in
  
  Printf.printf "\nSummary: %d/%d tests passed\n" passed (List.length tests)
