(** reg_C12 — packet DEF-C-12: the DATA004 "unusual PICTURE" sanity check
    rejected PICs the lexer accepts.

    Original repro: the check used the char class [9XSV()0-9]+ with an
    unanchored [Str.string_match] — so a legal "A(10)" (or any lowercase /
    edit-character picture: Z P + - , . $ B C D R * /) was flagged as
    unusual, while trailing junk after a matching prefix ("9(4)Q") was
    silently accepted. The lexer's [pic_string] class
    (Ss9XxAaVvZzPp+,.$Bb0CcDdRr*()/0-9-) is the authority.

    Because [Validator.validate_program] only returns warnings when the
    program also carries a real error, each fixture pairs the PIC under
    test with an unrelated STMT001 error so the diagnostic list is
    observable.

    + edit-character PICs (A, Z, lowercase x, $ …) carry no DATA004;
    + a picture outside the class (Q(4), reachable via the grammar's
      IDENTIFIER ( n ) picture form) still carries DATA004. *)

open OUnit2

let parse prog =
  match Cabol_parser.Parse.parse_string ~filename:"reg-c12.cabol" prog with
  | Ok p -> p
  | Error e -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error e)

let all_issue_codes prog =
  match Cabol_validation.Validator.validate_program (parse prog) with
  | Cabol_validation.Validator.Valid -> []
  | Cabol_validation.Validator.Invalid errors ->
      List.map
        (fun (e : Cabol_validation.Validator.validation_error) -> e.code)
        errors

(* STMT001 (MOVE to a literal) is the unrelated real error that makes the
   collector's warnings visible in the Invalid list. *)
let program pic =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c12.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FIELD PIC |} ^ pic ^ {|.

PROCEDURE DIVISION.
    MAIN.
        MOVE 3 TO "X"
        GO-BACK.

END CONTRACT reg-c12.
|}

let test_edit_character_pics_not_flagged _ =
  List.iter
    (fun pic ->
      let codes = all_issue_codes (program pic) in
      assert_bool
        (Printf.sprintf
           "legal picture %s must not be flagged DATA004, got [%s]"
           pic (String.concat ";" codes))
        (not (List.mem "DATA004" codes)))
    [ "A(10)"; "Z(4)9"; "x(32)"; "9(4).99"; "$$$9.99"; "+9(3)"; "-9(3)";
      "9(3),9(3)"; "B(2)X(2)"; "9(4)/"; "*(4)9"; "P(2)9(3)"; "9(4)CR" ]

let test_non_picture_character_is_flagged _ =
  let codes = all_issue_codes (program "Q(4)") in
  assert_bool
    (Printf.sprintf "Q(4) must be flagged DATA004, got [%s]"
       (String.concat ";" codes))
    (List.mem "DATA004" codes)

let () =
  run_test_tt_main
    ("reg-c12-pic-sanity"
    >::: [
           "lexer-legal edit pictures are not flagged"
           >:: test_edit_character_pics_not_flagged;
           "a genuinely unusual picture is flagged"
           >:: test_non_picture_character_is_flagged;
         ])
