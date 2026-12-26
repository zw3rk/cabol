(* DEF-F-13 — LSP ranged didChange must never diverge silently.

   Before the fix, [apply_one_change] validated nothing: a line beyond
   EOF mis-offset the edit (the range's lines simply never matched any
   real line, so the computed offsets drifted), and a character beyond
   EOL raised Invalid_argument out of Buffer.add_substring — which linol
   swallowed, dropping the change. Ranges are now validated against the
   document: out-of-range (or inverted) ranges reject the change
   ([None]); the caller keeps the previous content and logs. *)

open OUnit2
module TDCCE = Lsp.Types.TextDocumentContentChangeEvent
module DM = Cabol_lsp.Document_manager
module LS = Cabol_lsp.Lsp_state

let full_change text = TDCCE.create ~text ()

let ranged_change ~sl ~sc ~el ~ec text =
  let open Lsp.Types in
  let start_pos = Position.create ~line:sl ~character:sc in
  let end_pos = Position.create ~line:el ~character:ec in
  let range = Range.create ~start:start_pos ~end_:end_pos in
  TDCCE.create ~text ~range ()

let sample = "first\nsecond\nthird\n"

let test_full_update_applies _ =
  assert_equal (Some "replaced\n") (DM.apply_one_change sample (full_change "replaced\n"))

let test_in_range_incremental_applies _ =
  (* Insert "X" at start of "second". *)
  let out = DM.apply_one_change sample (ranged_change ~sl:1 ~sc:0 ~el:1 ~ec:0 "X") in
  assert_equal (Some "first\nXsecond\nthird\n") out

let test_in_range_replace_applies _ =
  let out = DM.apply_one_change sample (ranged_change ~sl:1 ~sc:0 ~el:1 ~ec:6 "SECOND") in
  assert_equal (Some "first\nSECOND\nthird\n") out

let test_line_beyond_eof_is_rejected _ =
  (* Line 99 does not exist; the old code silently mis-offset the edit. *)
  let out = DM.apply_one_change sample (ranged_change ~sl:99 ~sc:0 ~el:99 ~ec:1 "junk") in
  assert_bool "line beyond EOF must be rejected (None), not mis-applied"
    (out = None)

let test_character_beyond_eol_is_rejected _ =
  (* "second" is 6 chars; character 60 is past EOL. The old code raised
     Invalid_argument here. *)
  let out =
    try DM.apply_one_change sample (ranged_change ~sl:1 ~sc:60 ~el:1 ~ec:60 "junk")
    with Invalid_argument _ -> assert_failure "beyond-EOL range must be rejected, not raised"
  in
  assert_bool "character beyond EOL must be rejected (None)" (out = None)

let test_inverted_range_is_rejected _ =
  (* End before start: the old code produced a negative splice length
     path (Buffer.add_substring with end < start). Must be rejected. *)
  let out = DM.apply_one_change sample (ranged_change ~sl:1 ~sc:4 ~el:0 ~ec:0 "x") in
  assert_bool "inverted range must be rejected (None)" (out = None)

let test_rejected_sequence_is_rejected_wholesale _ =
  (* One bad range invalidates the whole change batch: apply_content_changes
     reports [None] and on_document_change keeps the previous content —
     no partial sequence is ever applied. *)
  let out =
    DM.apply_content_changes sample
      [ ranged_change ~sl:0 ~sc:0 ~el:0 ~ec:5 "FIRST";
        ranged_change ~sl:99 ~sc:0 ~el:99 ~ec:1 "junk" ]
  in
  assert_bool "a batch with one out-of-range change is rejected whole (None)"
    (out = None)

(* R2: ranged-change [character] is a UTF-16 code-unit column. *)
let test_ranged_change_utf16_insert _ =
  (* "😀ab": utf16 cols emoji=0..2, a=2, b=3. Insert X at utf16 3
     (after [a]) — byte offset 3 would splice inside the emoji. *)
  let out =
    DM.apply_one_change "😀ab\ncd\n" (ranged_change ~sl:0 ~sc:3 ~el:0 ~ec:3 "X")
  in
  assert_equal (Some "😀aXb\ncd\n") out

let test_ranged_change_utf16_eol_rejected _ =
  (* utf16 length of "😀ab" is 4; character 5 is past EOL even
     though the byte length is 6. *)
  let out =
    DM.apply_one_change "😀ab\ncd\n" (ranged_change ~sl:0 ~sc:5 ~el:0 ~ec:5 "X")
  in
  assert_bool "utf16 col beyond EOL must be rejected (None)" (out = None)

(* R2: client document versions are honored verbatim; a failed
   parse clears (never serves) the previous symbol table. *)
let valid_text =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. VERPROBE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-ITEM PIC X(10).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT VERPROBE.|}

let broke_text = "IDENTIFICATION DIVISION.\n@@@\n"

let mk_uri s = Lsp.Types.DocumentUri.t_of_yojson (`String s)

let open_doc state uri version text =
  let open Lsp.Types in
  let td =
    TextDocumentItem.create ~uri ~languageId:"cabol" ~version ~text
  in
  let params = DidOpenTextDocumentParams.create ~textDocument:td in
  ignore (DM.on_document_open state params)

let change_doc state uri version text =
  let open Lsp.Types in
  let td = VersionedTextDocumentIdentifier.create ~uri ~version in
  let params =
    DidChangeTextDocumentParams.create ~textDocument:td
      ~contentChanges:[ full_change text ]
  in
  ignore (DM.on_document_change state params)

let get_doc state uri = LS.get_document state uri

let test_version_stored_verbatim_and_stale_rejected _ =
  let state = LS.create () in
  let uri = mk_uri "file:///verprobe.cabol" in
  open_doc state uri 1 valid_text;
  (match get_doc state uri with
   | Some doc -> assert_equal ~msg:"didOpen version stored verbatim" 1 doc.version
   | None -> assert_failure "document missing after didOpen");
  (* Jump 1 -> 7: stored version is the client's 7, not a
     synthesized +1 (which would store 2). *)
  change_doc state uri 7 valid_text;
  (match get_doc state uri with
   | Some doc -> assert_equal ~msg:"didChange version stored verbatim" 7 doc.version
   | None -> assert_failure "document missing after didChange");
  (* Stale version 3 (< 7) with different text: rejected whole. *)
  change_doc state uri 3 broke_text;
  (match get_doc state uri with
   | Some doc ->
       assert_equal ~msg:"stale version not stored" 7 doc.version;
       assert_equal ~msg:"stale content not applied" valid_text doc.content
   | None -> assert_failure "document missing after stale change")

let test_failed_parse_clears_stale_symbols _ =
  let state = LS.create () in
  let uri = mk_uri "file:///staleprobe.cabol" in
  open_doc state uri 1 valid_text;
  assert_bool "WS-ITEM known after valid parse"
    (LS.find_symbol_info state uri "WS-ITEM" <> None);
  change_doc state uri 2 broke_text;
  assert_bool "WS-ITEM cleared after failed parse (no stale symbols)"
    (LS.find_symbol_info state uri "WS-ITEM" = None);
  (match get_doc state uri with
   | Some doc -> assert_equal ~msg:"document symbols cleared" [] doc.symbols
   | None -> assert_failure "document missing after failed parse");
  (* And a later valid change repopulates the table. *)
  change_doc state uri 3 valid_text;
  assert_bool "WS-ITEM known again after valid re-parse"
    (LS.find_symbol_info state uri "WS-ITEM" <> None)

(* R2: equal-version didChange is stale too ([<=], not [<]). *)
let test_equal_version_rejected _ =
  let state = LS.create () in
  let uri = mk_uri "file:///eqprobe.cabol" in
  open_doc state uri 3 valid_text;
  change_doc state uri 3 broke_text;
  (match get_doc state uri with
   | Some doc ->
       assert_equal ~msg:"equal version not stored as new" 3 doc.version;
       assert_equal ~msg:"equal-version content not applied" valid_text
         doc.content
   | None -> assert_failure "document missing after equal-version change")

(* R2: lone-CR ([\\r]) and CRLF line endings in ranged changes. *)
let test_lone_cr_ranged_applies _ =
  let out =
    DM.apply_one_change "first\rsecond\rthird\r"
      (ranged_change ~sl:1 ~sc:0 ~el:1 ~ec:6 "SECOND")
  in
  assert_equal (Some "first\rSECOND\rthird\r") out

let test_crlf_ranged_applies _ =
  let out =
    DM.apply_one_change "first\r\nsecond\r\nthird\r\n"
      (ranged_change ~sl:1 ~sc:0 ~el:1 ~ec:6 "SECOND")
  in
  assert_equal (Some "first\r\nSECOND\r\nthird\r\n") out;

  let out =
    DM.apply_one_change "first\r\nsecond\r\nthird\r\n"
      (ranged_change ~sl:2 ~sc:0 ~el:2 ~ec:0 "X")
  in
  assert_equal (Some "first\r\nsecond\r\nXthird\r\n") out

let test_split_lines_endings _ =
  let open Cabol_lsp in
  assert_equal [ ""; "a"; "b"; "c"; "" ]
    (Lsp_protocol.split_lines "\na\rb\r\nc\n");
  assert_equal "b" (Lsp_protocol.line_at "a\rb\nc" 1);
  assert_equal "b" (Lsp_protocol.line_at "a\r\nb\r\nc" 1)

let suite =
  "lsp_document_sync (DEF-F-13)" >::: [
    "full update applies" >:: test_full_update_applies;
    "in-range insert applies" >:: test_in_range_incremental_applies;
    "in-range replace applies" >:: test_in_range_replace_applies;
    "line beyond EOF rejected" >:: test_line_beyond_eof_is_rejected;
    "character beyond EOL rejected without raising"
    >:: test_character_beyond_eol_is_rejected;
    "inverted range rejected" >:: test_inverted_range_is_rejected;
    "sequence with a bad range rejected wholesale"
    >:: test_rejected_sequence_is_rejected_wholesale;
    "ranged insert uses utf16 columns" >:: test_ranged_change_utf16_insert;
    "ranged utf16 col beyond EOL rejected"
    >:: test_ranged_change_utf16_eol_rejected;
    "client version stored verbatim, stale rejected"
    >:: test_version_stored_verbatim_and_stale_rejected;
    "failed parse clears stale symbols"
    >:: test_failed_parse_clears_stale_symbols;
    "equal-version didChange rejected (R2)"
    >:: test_equal_version_rejected;
    "lone-CR ranged change applies (R2)" >:: test_lone_cr_ranged_applies;
    "CRLF ranged change applies (R2)" >:: test_crlf_ranged_applies;
    "split_lines honors CR/LF/CRLF (R2)" >:: test_split_lines_endings;
  ]

let () = run_test_tt_main suite
