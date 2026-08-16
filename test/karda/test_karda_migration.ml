(** R5 — Karda tabular-dialect retirement.

    Karda is an APL/K/q-inspired array language. These tests pin the public
    migration boundary: every retired tabular form is rejected with the exact
    located [KARD-E1008], and every genuine array form stays green. The
    detector must be token-aware, so comments, string contents, and
    identifiers that merely contain a retired word are not triggers. *)

open OUnit2
open Cabol_karda

module M = Karda.Migration

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

(* ------------------------------------------------------------------ *)
(* Retired forms are detected, at the first significant tabular token. *)
(* ------------------------------------------------------------------ *)

let assert_hit ~msg ~token ~line ~column src =
  match M.detect src with
  | None -> assert_failure (msg ^ ": expected a KARD-E1008 hit, got none")
  | Some hit ->
      assert_equal ~msg:(msg ^ ": token") ~printer:(fun s -> s) token hit.M.token;
      assert_equal ~msg:(msg ^ ": line") ~printer:string_of_int line hit.M.line;
      assert_equal ~msg:(msg ^ ": column") ~printer:string_of_int column
        hit.M.column

let assert_clean ~msg src =
  match M.detect src with
  | None -> ()
  | Some hit ->
      assert_failure
        (Printf.sprintf "%s: expected no migration hit, got %S at %d:%d" msg
           hit.M.token hit.M.line hit.M.column)

let test_retired_leading_keywords _ =
  assert_hit ~msg:"TABLE" ~token:"TABLE" ~line:1 ~column:1 "TABLE t\n";
  assert_hit ~msg:"ROW" ~token:"ROW" ~line:1 ~column:1 "ROW a 10\n";
  assert_hit ~msg:"SCHEMA" ~token:"SCHEMA" ~line:1 ~column:1
    "SCHEMA T = { id : INT }\n";
  assert_hit ~msg:"THRESHOLD" ~token:"THRESHOLD" ~line:1 ~column:1
    "THRESHOLD 25\n";
  assert_hit ~msg:"CONSTRAINT" ~token:"CONSTRAINT" ~line:1 ~column:1
    "CONSTRAINT enough IS SUM >= 25\n"

let test_sum_column_is_tabular _ =
  (* "ok: total = SUM(val)" — S is the 13th character. *)
  assert_hit ~msg:"SUM(col)" ~token:"SUM" ~line:1 ~column:13
    "ok: total = SUM(val)\n";
  assert_hit ~msg:"SUM ( col )" ~token:"SUM" ~line:1 ~column:13
    "ok: total = SUM ( val )\n"

(** The WO example: the report must name the {e first} offending token, so a
    mixed vector+table source rejects at the table line, not at the top. *)
let test_first_offending_token_in_mixed_source _ =
  assert_hit ~msg:"mixed vector+table" ~token:"TABLE" ~line:3 ~column:1
    "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\nTABLE t\nROW a 1\n"

(** Blank lines and comments are skipped before the first significant token,
    and the reported position is the real one in the file. *)
let test_position_skips_blanks_and_comments _ =
  assert_hit ~msg:"leading blanks/comments" ~token:"TABLE" ~line:4 ~column:3
    "% a comment mentioning TABLE\n\n# another\n  TABLE t\n"

let test_case_insensitive_keywords _ =
  assert_hit ~msg:"lowercase" ~token:"TABLE" ~line:1 ~column:1 "table t\n";
  assert_hit ~msg:"mixed case" ~token:"ROW" ~line:1 ~column:1 "Row a 10\n"

(* ------------------------------------------------------------------ *)
(* Non-triggers: comments, strings, identifiers, real array syntax.    *)
(* ------------------------------------------------------------------ *)

let test_comments_are_not_triggers _ =
  assert_clean ~msg:"percent comment"
    "% TABLE ROW SCHEMA THRESHOLD CONSTRAINT SUM(col)\nASSERT \"ben\" IN SIGNERS\n";
  assert_clean ~msg:"hash comment"
    "# TABLE t\n# ROW a 1\nASSERT \"ben\" IN SIGNERS\n";
  assert_clean ~msg:"slash comment"
    "// TABLE t\nASSERT \"ben\" IN SIGNERS\n"

let test_string_contents_are_not_triggers _ =
  assert_clean ~msg:"string mentions TABLE" "ASSERT \"TABLE\" IN SIGNERS\n";
  assert_clean ~msg:"string mentions ROW" "PAID-TO \"ROW a 1\" >= 40\n";
  assert_clean ~msg:"escaped quote inside string"
    "PAID-TO \"he said \\\"TABLE\\\" once\" >= 40\n"

let test_identifiers_containing_retired_words _ =
  assert_clean ~msg:"table_total identifier" "table_total: +/ amounts\n";
  assert_clean ~msg:"rowcount identifier" "rowcount: # amounts\n";
  assert_clean ~msg:"mid-statement word" "total: +/ sums\n"

let test_vector_assert_stays_valid _ =
  assert_clean ~msg:"ASSERT ben" "ASSERT \"ben\" IN SIGNERS\n";
  assert_clean ~msg:"ASSERT cust" "ASSERT \"cust\" IN SIGNERS\n";
  assert_clean ~msg:"ASSERT any value" "ASSERT \"whoever\" IN SIGNERS\n";
  (* The vector form is a whole statement; a table-form ASSERT is not. *)
  assert_hit ~msg:"ASSERT threshold alias" ~token:"ASSERT" ~line:1 ~column:1
    "ASSERT enough SUM(val) >= 25\n";
  assert_hit ~msg:"ASSERT with trailing token" ~token:"ASSERT" ~line:1 ~column:1
    "ASSERT \"ben\" IN SIGNERS EXTRA\n"

let test_live_vector_sources_stay_clean _ =
  assert_clean ~msg:"FC01 vesting"
    "% FC01 vesting residual SC vector\nASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\n";
  assert_clean ~msg:"FC03 signer count"
    "% FC03 multisig threshold residual SC\nSIGNER-COUNT 2 OF \"a1\" \"a2\" \"a3\"\n";
  assert_clean ~msg:"FC05 multi-leg"
    "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\nPAID-TO \"ben\" >= 40\n"

(* ------------------------------------------------------------------ *)
(* Diagnostic shape.                                                    *)
(* ------------------------------------------------------------------ *)

let test_code_and_message_body _ =
  let hit =
    match M.detect "TABLE t\n" with
    | Some hit -> hit
    | None -> assert_failure "expected a hit"
  in
  assert_equal ~printer:(fun s -> s) "KARD-E1008" M.code;
  let body = M.message hit in
  assert_bool "message states the dialect is not Karda"
    (contains ~sub:"not Karda" body);
  assert_bool "message names CardaSQL as separate future work"
    (contains ~sub:"CardaSQL" body);
  let error = M.error hit in
  assert_equal ~msg:"library code" ~printer:(fun s -> s) "KARD-E1008"
    error.Typed.code;
  assert_bool "library and CLI share the message body"
    (error.Typed.message = body)

(** The CLI rendering must carry the actual path, line, and column. *)
let test_located_cli_rendering _ =
  let hit =
    match M.detect "ASSERT \"ben\" IN SIGNERS\nTABLE t\n" with
    | Some hit -> hit
    | None -> assert_failure "expected a hit"
  in
  let text = M.located ~path:"examples/karda/legacy.karda" hit in
  assert_bool "names the source path"
    (contains ~sub:"examples/karda/legacy.karda" text);
  assert_bool "carries line and column" (contains ~sub:":2:1:" text);
  assert_bool "carries the code" (contains ~sub:"KARD-E1008" text);
  assert_bool "carries the shared body" (contains ~sub:(M.message hit) text)

let suite =
  "karda_migration"
  >::: [
         "retired leading keywords" >:: test_retired_leading_keywords;
         "SUM(column) is tabular" >:: test_sum_column_is_tabular;
         "first offending token in mixed source"
         >:: test_first_offending_token_in_mixed_source;
         "position skips blanks and comments"
         >:: test_position_skips_blanks_and_comments;
         "keywords are case-insensitive" >:: test_case_insensitive_keywords;
         "comments are not triggers" >:: test_comments_are_not_triggers;
         "string contents are not triggers"
         >:: test_string_contents_are_not_triggers;
         "identifiers containing retired words"
         >:: test_identifiers_containing_retired_words;
         "ASSERT IN SIGNERS stays valid" >:: test_vector_assert_stays_valid;
         "live vector sources stay clean" >:: test_live_vector_sources_stay_clean;
         "code and message body" >:: test_code_and_message_body;
         "located CLI rendering" >:: test_located_cli_rendering;
       ]

let () = run_test_tt_main suite
