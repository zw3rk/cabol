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
  ]

let () = run_test_tt_main suite
