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
    ( "rename offsets count utf16 units (astral = 2)" >:: fun _ ->
      (* text bytes: emoji(4B) space MOVE space FOO . \n MOVE space FOO .
         FOO #1 byte 10 / utf16 8; FOO #2 line 1 utf16 col 5. *)
      let text = "😀 MOVE FOO.\nMOVE FOO.\n" in
      let p1 =
        Cabol_lsp.Lsp_rename.offset_to_position text 10
      in
      assert_equal 0 p1.Lsp.Types.Position.line;
      assert_equal 8 p1.character;
      let p2 =
        Cabol_lsp.Lsp_rename.offset_to_position text 20
      in
      assert_equal 1 p2.line;
      assert_equal 5 p2.character;
      (* End-to-end through workspace_edit: first edit range. *)
      let uri =
        Lsp.Types.DocumentUri.t_of_yojson (`String "file:///t.cabol")
      in
      match
        Cabol_lsp.Lsp_rename.workspace_edit ~uri ~text ~old_name:"FOO"
          ~new_name:"BAR"
      with
      | None -> assert_failure "rename produced no edit"
      | Some edit -> (
          match edit.Lsp.Types.WorkspaceEdit.changes with
          | Some [ (_, edits) ] -> (
              match edits with
              | e1 :: _ ->
                  assert_equal 8
                    e1.Lsp.Types.TextEdit.range.start.character;
                  assert_equal 11 e1.range.end_.character
              | [] -> assert_failure "no edits")
          | _ -> assert_failure "unexpected edit shape") );
    ( "get_text_at_range slices by utf16 columns" >:: fun _ ->
      let open Lsp.Types in
      let mk_range sl sc el ec =
        Range.create
          ~start:(Position.create ~line:sl ~character:sc)
          ~end_:(Position.create ~line:el ~character:ec)
      in
      (* "a😀b": utf16 a=0, emoji=1..3, b=3..4 *)
      assert_equal (Some "😀")
        (Cabol_lsp.Lsp_utils.get_text_at_range "a😀b\n" (mk_range 0 1 0 3));
      assert_equal (Some "b")
        (Cabol_lsp.Lsp_utils.get_text_at_range "a😀b\n" (mk_range 0 3 0 4));
      (* multi-line: "😀x" + "yz" from after emoji to col 1 *)
      assert_equal (Some "x\ny")
        (Cabol_lsp.Lsp_utils.get_text_at_range "😀x\nyz\n" (mk_range 0 2 1 1));
      (* utf16 col past EOL (byte len 6 would accept 5) is rejected *)
      assert_equal None
        (Cabol_lsp.Lsp_utils.get_text_at_range "😀ab\n" (mk_range 0 5 0 5)) );
    ( "semantic tokens emit utf16 starts/lengths" >:: fun _ ->
      let tbl = Hashtbl.create 4 in
      Hashtbl.add tbl "FOO" Lsp.Types.SemanticTokenTypes.Variable;
      Hashtbl.add tbl "BAR" Lsp.Types.SemanticTokenTypes.Function;
      let toks =
        Cabol_lsp.Lsp_semantic_tokens.scan_tokens "😀 FOO BAR\n" tbl
      in
      assert_equal
        [
          (0, 3, 3, Lsp.Types.SemanticTokenTypes.Variable);
          (0, 7, 3, Lsp.Types.SemanticTokenTypes.Function);
        ]
        toks );
    ( "folding range in content converts characters" >:: fun _ ->
      let loc =
        {
          Cabol_common.Ast.filename = "t.cabol";
          line_start = 2;
          line_end = 3;
          col_start = 4 (* byte col just after the emoji *);
          col_end = 5;
        }
      in
      let r =
        Cabol_lsp.Lsp_folding.folding_range_of_location_in_content
          "x\n😀01 WS-DATA.\n05 I PIC X.\n" loc
      in
      assert_equal (Some 2) r.Lsp.Types.FoldingRange.startCharacter;
      assert_equal (Some 5) r.endCharacter );
    ( "cabol symbols in content convert to utf16" >:: fun _ ->
      let content =
        {|IDENTIFICATION DIVISION.
CONTRACT-ID. UTF16SYM.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-B PIC X(4) VALUE "😀😀".

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT UTF16SYM.|}
      in
      match Cabol_parser.Parse.parse_string ~filename:"t.cabol" content with
      | Error _ -> assert_failure "parse failed"
      | Ok prog ->
          let syms =
            Cabol_lsp.Lsp_utils.extract_symbols_in_content content prog
          in
          let wsb =
            List.find_opt
              (fun (s : Cabol_lsp.Lsp_types.symbol_info) -> s.name = "WS-B")
              syms
          in
          (match wsb with
           | None -> assert_failure "WS-B symbol missing"
           | Some s ->
               let { Lsp.Types.Range.start; _ } = s.definition_loc.range in
               (* The entry's end column sits after the VALUE
                  string holding two astral emoji: byte end minus
                  utf16 end is exactly 4 (2 units saved per emoji).
                  The legacy byte form and the content-aware form
                  must differ by precisely that. *)
               let legacy =
                 Cabol_lsp.Lsp_utils.extract_symbols prog
               in
               let wsb_legacy =
                 List.find_opt
                   (fun (x : Cabol_lsp.Lsp_types.symbol_info) ->
                     x.name = "WS-B")
                   legacy
               in
               (match wsb_legacy with
                | None -> assert_failure "WS-B legacy symbol missing"
                | Some l ->
                    assert_equal ~printer:string_of_int 4
                      (l.definition_loc.range.end_.character
                       - s.definition_loc.range.end_.character);
                    assert_equal ~printer:string_of_int 9 start.line;
                    (* entry loc begins at the item name (col 3,
                       after [01 ]) on both forms *)
                    assert_equal ~printer:string_of_int 3
                      start.character) ) );
    ( "inlay hints in content convert positions" >:: fun _ ->
      let content =
        {|IDENTIFICATION DIVISION.
CONTRACT-ID. UTF16INLAY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-ITEM PIC X(10).

PROCEDURE DIVISION.
MAIN.
    MOVE "😀" TO WS-ITEM.
    ACCEPT.

END CONTRACT UTF16INLAY.|}
      in
      match Cabol_parser.Parse.parse_string ~filename:"t.cabol" content with
      | Error _ -> assert_failure "parse failed"
      | Ok prog ->
          let open Lsp.Types in
          let range =
            Range.create
              ~start:(Position.create ~line:0 ~character:0)
              ~end_:(Position.create ~line:1000 ~character:0)
          in
          let hints =
            Cabol_lsp.Lsp_inlay.hints_for_range_in_content content prog range
          in
          let pic_hint =
            List.find_opt
              (fun (h : InlayHint.t) -> h.label = `String ": X(10)")
              hints
          in
          (match pic_hint with
           | None -> assert_failure "PIC inlay hint missing"
           | Some h ->
               (* WS-ITEM operand ends at utf16 col 24 on its line:
                  4sp MOVE sp " emoji(2) " sp TO sp WS-ITEM(7) = 24
                  (26 bytes). *)
               assert_equal ~printer:string_of_int 13 h.position.line;
               assert_equal ~printer:string_of_int 24 h.position.character) );
    ( "sibling frontend symbols convert to utf16 (Pascard)" >:: fun _ ->
      let content =
        "program T;\nuses PlutusV3;\nplutus v3;\nconst Msg: Integer = 1; { é -} var Alpha: Integer;\nbegin accept end.\n"
      in
      let syms =
        Cabol_lsp.Frontend_adapter.document_symbols
          Cabol_lsp.Frontend_adapter.Pascard ~filename:"t.pascard" content
      in
      let rec flatten acc (s : Lsp.Types.DocumentSymbol.t) =
        let acc = s :: acc in
        match s.children with
        | None -> acc
        | Some kids -> List.fold_left flatten acc kids
      in
      let alpha =
        List.find_opt
          (fun (s : Lsp.Types.DocumentSymbol.t) -> s.name = "Alpha")
          (List.fold_left flatten [] syms)
      in
      match alpha with
      | None ->
          assert_failure
            ("Alpha symbol missing; got: "
             ^ String.concat "," (List.map (fun (x : Lsp.Types.DocumentSymbol.t) -> x.name) syms))
      | Some s ->
          (* Alpha follows the comment on the same line:
             byte col 36, utf16 col 35 (é = 1 unit / 2 bytes) *)
          assert_equal ~printer:string_of_int 3
            s.selectionRange.start.line;
          assert_equal ~printer:string_of_int 35
            s.selectionRange.start.character );
    ( "parse-error diagnostic spans whole codepoint" >:: fun _ ->
      let mk_err column =
        {
          Cabol_parser.Parse.filename = "t.cabol";
          line = 1;
          column;
          diagnostic_code = None;
          message = "boom";
          source_line = None;
        }
      in
      (* emoji at byte col 2: utf16 span 2..4 (width 2) *)
      let d =
        Cabol_lsp.Diagnostics.diagnostics_from_parse_error
          ~content:"ab😀cd\n" (mk_err 2)
      in
      assert_equal 2 d.range.start.character;
      assert_equal 4 d.range.end_.character;
      (* é (BMP) at byte col 2: utf16 span 2..3 (width 1) *)
      let d2 =
        Cabol_lsp.Diagnostics.diagnostics_from_parse_error
          ~content:"abéx\n" (mk_err 2)
      in
      assert_equal 2 d2.range.start.character;
      assert_equal 3 d2.range.end_.character );
    ( "sibling word_at converts utf16 column first" >:: fun _ ->
      (* ["😀" Alpha]: Alpha starts at utf16 col 5 (byte col 7);
         a byte-indexed read at col 5 lands inside the emoji. *)
      let content = "\"😀\" Alpha\n" in
      assert_equal (Some "Alpha")
        (Cabol_lsp.Frontend_adapter.word_at
           Cabol_lsp.Frontend_adapter.Pascard ~content ~line:0
           ~character:5) );
  ]

let () = run_test_tt_main ("utf16-columns" >::: tests)
