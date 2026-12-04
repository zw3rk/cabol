(** DRY-4 regressions: [decode_mapping_segment] must validate arity
    before moving the cursor, matching the Source Map v3 reader (which
    accepts only 1, 4, or 5 fields). The old shape added the generated
    column delta first, so a rejected arity-2/3 segment shifted every
    later segment on the line, and the open tail accepted arity 6+. *)

open OUnit2

let test_rejected_arity_leaves_cursor _ =
  let state = Vlq_decoder.create_decode_state () in
  assert_equal ~msg:"arity 2 must be rejected" None
    (Vlq_decoder.decode_mapping_segment state [ 2; 3 ]);
  assert_equal ~msg:"arity 3 must be rejected" None
    (Vlq_decoder.decode_mapping_segment state [ 2; 3; 4 ]);
  assert_equal ~msg:"arity 6 must be rejected like the reader" None
    (Vlq_decoder.decode_mapping_segment state [ 1; 2; 3; 4; 5; 6 ]);
  assert_equal ~msg:"arity 0 must be rejected" None
    (Vlq_decoder.decode_mapping_segment state []);
  (* The cursor must be unmoved: a following 1-field delta lands exactly. *)
  assert_equal ~msg:"rejected segments must not shift the line cursor"
    ~printer:(fun s -> s)
    "generated_col = 5"
    (match Vlq_decoder.decode_mapping_segment state [ 5 ] with
    | Some s -> s
    | None -> assert_failure "valid 1-field segment rejected")

let test_valid_arities_decode _ =
  let state = Vlq_decoder.create_decode_state () in
  assert_equal ~printer:(fun s -> s) "generated_col = 3"
    (match Vlq_decoder.decode_mapping_segment state [ 3 ] with
    | Some s -> s
    | None -> assert_failure "1-field segment rejected");
  assert_equal ~printer:(fun s -> s)
    "generated_col = 5, source_file = 0, source_line = 1, source_col = 2"
    (match Vlq_decoder.decode_mapping_segment state [ 2; 0; 1; 2 ] with
    | Some s -> s
    | None -> assert_failure "4-field segment rejected");
  assert_equal ~printer:(fun s -> s)
    "generated_col = 6, source_file = 0, source_line = 1, source_col = 2, \
     name_idx = 1"
    (match Vlq_decoder.decode_mapping_segment state [ 1; 0; 0; 0; 1 ] with
    | Some s -> s
    | None -> assert_failure "5-field segment rejected")

let suite =
  "vlq decoder" >::: [
    "rejected arity leaves cursor" >:: test_rejected_arity_leaves_cursor;
    "valid arities decode" >:: test_valid_arities_decode;
  ]

let () = run_test_tt_main suite
