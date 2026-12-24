(* Wave 5B 2b: LSP UTF-16 <-> UTF-8 byte column conversion.
   LSP positions count UTF-16 code units; parser columns count UTF-8
   bytes. Non-ASCII lines (em-dash, ℓ, astral emoji) must round-trip. *)

open OUnit2
open Cabol_lsp.Lsp_protocol

let line = "a—bℓ😀z" (* a, —(U+2014,3B), b, ℓ(U+2113,3B), 😀(U+1F600,4B,2 units), z *)

let tests =
  [
    ( "ascii identity" >:: fun _ ->
      assert_equal 0 (utf16_col_of_utf8_byte_col "abc" 0);
      assert_equal 3 (utf16_col_of_utf8_byte_col "abc" 3);
      assert_equal 2 (utf8_byte_col_of_utf16_col "abc" 2) );
    ( "em-dash: byte 4 (after —) is utf16 2" >:: fun _ ->
      (* bytes: a=0, —=1..3, b=4 | utf16: a=0, —=1, b=2 *)
      assert_equal 2 (utf16_col_of_utf8_byte_col line 4);
      assert_equal 4 (utf8_byte_col_of_utf16_col line 2) );
    ( "ell: byte 8 is utf16 4" >:: fun _ ->
      (* bytes: b=4, ℓ=5..7, 😀=8..11 | utf16: b=2, ℓ=3, 😀=4..5 *)
      assert_equal 4 (utf16_col_of_utf8_byte_col line 8);
      assert_equal 8 (utf8_byte_col_of_utf16_col line 4) );
    ( "astral emoji counts 2 utf16 units" >:: fun _ ->
      assert_equal 6 (utf16_col_of_utf8_byte_col line 12);
      assert_equal 12 (utf8_byte_col_of_utf16_col line 6);
      assert_equal 7 (utf16_col_of_utf8_byte_col line 13);
      assert_equal 13 (utf8_byte_col_of_utf16_col line 7) );
    ( "mid-surrogate utf16 column clamps to codepoint start" >:: fun _ ->
      (* utf16 col 5 is inside 😀 (units 4..5 spanning bytes 8..11) *)
      assert_equal 8 (utf8_byte_col_of_utf16_col line 5) );
    ( "mid-codepoint byte column counts whole codepoints only" >:: fun _ ->
      assert_equal 1 (utf16_col_of_utf8_byte_col line 2);
      assert_equal 1 (utf16_col_of_utf8_byte_col line 3) );
    ( "round trip every boundary" >:: fun _ ->
      List.iter
        (fun byte_col ->
          let utf16 = utf16_col_of_utf8_byte_col line byte_col in
          assert_equal ~msg:(Printf.sprintf "byte %d" byte_col) byte_col
            (utf8_byte_col_of_utf16_col line utf16))
        [ 0; 1; 4; 5; 8; 12; 13 ] );
    ( "clamping beyond line end" >:: fun _ ->
      assert_equal 7 (utf16_col_of_utf8_byte_col line 999);
      assert_equal 13 (utf8_byte_col_of_utf16_col line 999);
      assert_equal 0 (utf16_col_of_utf8_byte_col line (-3));
      assert_equal 0 (utf8_byte_col_of_utf16_col line (-1)) );
    ( "range_of_loc_in_content converts both ends" >:: fun _ ->
      let content = "x\n" ^ line ^ "\n" in
      let loc =
        {
          Cabol_common.Ast.filename = "t.cabol";
          line_start = 2;
          line_end = 2;
          col_start = 4 (* byte col of b *);
          col_end = 12 (* byte col after emoji *);
        }
      in
      let range = range_of_loc_in_content content loc in
      assert_equal 1 range.Lsp.Types.Range.start.Lsp.Types.Position.line;
      assert_equal 2 range.start.character;
      assert_equal 6 range.end_.character );
    ( "range_of_loc_in_content past last line clamps" >:: fun _ ->
      let loc =
        {
          Cabol_common.Ast.filename = "t.cabol";
          line_start = 9;
          line_end = 9;
          col_start = 3;
          col_end = 5;
        }
      in
      let range = range_of_loc_in_content "only\n" loc in
      assert_equal 0 range.start.character;
      assert_equal 0 range.end_.character );
  ]

let () = run_test_tt_main ("utf16-columns" >::: tests)
