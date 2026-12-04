(* Test PIC clause type descriptions *)

let test_pics = [
  ("9(10)", "10-digit number");
  ("S9(18)", "signed 18-digit number");
  ("X(20)", "20-character alphanumeric field");
  ("A(5)", "5-character alphabetic field");
  ("9(10)V99", "10-digit number with 2 decimal places");
  ("S9(5)V999", "signed 5-digit number with 3 decimal places");
  ("ZZZ9", "4-digit number with zero suppression");
  ("-999", "signed 3-digit number");
  ("9999.99", "4-digit number with 2 decimal places");
]

let () =
  Printf.printf "PIC clause type descriptions:\n";
  List.iter (fun (pic, expected) ->
    let actual = Cabol_lsp.Lsp_utils.pic_clause_example pic in
    Printf.printf "  PIC %-15s -> %s\n" pic actual;
    if actual <> expected then
      Printf.printf "    (expected: %s)\n" expected
  ) test_pics