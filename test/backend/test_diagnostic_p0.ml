(** Wave P0 diagnostic plumbing: canonical 0-based columns,
    help/related rendering, source excerpts, did-you-mean, and
    column-0 preservation through the family emit seam. *)

open OUnit2
module D = Cabol_backend.Diagnostic
module S = Cabol_backend.Diagnostic_suggest

let loc ?(file = "t.karda") line col_start col_end =
  { D.filename = file; line_start = line; line_end = line; col_start
  ; col_end }

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

let tests =
  "diagnostic_p0" >::: [
    ( "to_string prints col_start+1 unconditionally (col 0 -> :1)"
    >:: fun _ ->
      let d =
        D.error ~code:"TEST-E1" ~message:"boom"
          ~primary:(loc 3 0 4) ~language_id:"karda" ()
      in
      assert_equal "t.karda:3:1: error: [TEST-E1] boom" (D.to_string d) );
    ( "to_string renders help:, notes, and related notes"
    >:: fun _ ->
      let d =
        D.error ~code:"TEST-E2" ~message:"dup"
          ~primary:(loc 5 2 5)
          ~related:[ { D.loc = loc 1 0 3; message = "first defined here" } ]
          ~notes:[ "kept note" ] ~help:"rename one" ~language_id:"linada"
          ()
      in
      let text = D.to_string d in
      assert_bool "help line" (contains text "help: rename one");
      assert_bool "note line" (contains text "note: kept note");
      assert_bool "related location 1-based"
        (contains text "note: t.karda:1:1: first defined here") );
    ( "hint constructor carries Hint severity"
    >:: fun _ ->
      let d = D.hint ~code:"TEST-H1" ~message:"try x" () in
      assert_equal D.Hint d.D.severity;
      assert_equal "hint: [TEST-H1] try x" (D.to_string d) );
    ( "render_with_source underlines the stored span"
    >:: fun _ ->
      let source = "let x = 1\nlet y = foo\n" in
      let d =
        D.error ~code:"TEST-E3" ~message:"unknown"
          ~primary:(loc 2 8 11) ~help:"did you mean 'x'?" ()
      in
      let text = D.render_with_source ~source d in
      assert_bool "source line" (contains text "2 | let y = foo");
      assert_bool "three carets" (contains text "        ^^^");
      assert_bool "help preserved" (contains text "help: did you mean 'x'?") );
    ( "render_with_source degrades to to_string without source"
    >:: fun _ ->
      let d =
        D.error ~code:"TEST-E4" ~message:"plain" ~primary:(loc 1 0 1) ()
      in
      assert_equal (D.to_string d) (D.render_with_source d) );
    ( "render_with_source minimum one caret for zero-width span"
    >:: fun _ ->
      let d =
        D.error ~code:"TEST-E5" ~message:"eof" ~primary:(loc 1 3 3) ()
      in
      let text = D.render_with_source ~source:"abc\n" d in
      assert_bool "single caret" (contains text "   ^") );
    ( "levenshtein basics" >:: fun _ ->
      assert_equal 0 (S.levenshtein "" "");
      assert_equal 3 (S.levenshtein "kitten" "sitting");
      assert_equal 1 (S.levenshtein "accep" "accept") );
    ( "did_you_mean skips exact match and respects max_dist"
    >:: fun _ ->
      assert_equal None (S.did_you_mean "accept" [ "accept"; "reject" ]);
      assert_equal (Some "accept")
        (S.did_you_mean "accep" [ "reject"; "accept" ]);
      assert_equal None (S.did_you_mean "zzzzzz" [ "accept" ]) );
    ( "did_you_mean case-insensitive keeps candidate spelling"
    >:: fun _ ->
      assert_equal (Some "Accept")
        (S.did_you_mean ~case_insensitive:true "accep" [ "Accept" ]) );
    ( "format_unknown message+help with capped candidates" >:: fun _ ->
      let msg, help =
        S.format_unknown ~kind:"field" ~name:"deadln"
          [ "deadline"; "beneficiary"; "fee" ]
      in
      assert_bool "suggestion in message"
        (contains msg "did you mean 'deadline'?");
      (match help with
      | Some h ->
          assert_bool "available list" (contains h "Available: deadline");
          assert_bool "all named" (contains h "beneficiary")
      | None -> assert_failure "expected help") );
    ( "format_unknown caps the candidate list" >:: fun _ ->
      let cands = List.init 12 (fun i -> "f" ^ string_of_int i) in
      let _, help =
        S.format_unknown ~max_candidates:3 ~kind:"field" ~name:"zz" cands
      in
      (match help with
      | Some h ->
          assert_bool "cap note" (contains h "... (9 more)")
      | None -> assert_failure "expected help") );
    ( "family emit preserves column-0 errors" >:: fun _ ->
      let d =
        D.error ~code:"TEST-E6" ~message:"at col zero"
          ~primary:(loc 1 0 0) ()
      in
      (match Cabol_backend.Family_diagnostic_emit.stderr_line [ d ] with
      | Some line ->
          assert_bool "line emitted" (String.length line > 0)
      | None -> assert_failure "column-0 error dropped by stderr_line") );
    ( "family emit falls back for unlocated errors" >:: fun _ ->
      let d = D.error ~code:"TEST-E7" ~message:"nowhere" () in
      assert_equal None
        (Cabol_backend.Family_diagnostic_emit.stderr_line [ d ]);
      (* emit_failure must still print (stderr side effect) and
         report true rather than empty output. *)
      assert_bool "unlocated error still emitted"
        (Cabol_backend.Family_diagnostic_emit.emit_failure
           ~empty_stdout:false [ d ]) );
  ]

let () = run_test_tt_main tests
