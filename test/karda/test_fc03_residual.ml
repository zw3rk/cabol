open OUnit2
open Cabol_karda

module F = Fc03_residual
module S = Karda.Syntax
module T = Karda.Typed
module I = Array_ir

(** ADDENDUM 12(3)(7) (lane 90 r30 B3): the older canonical surface is
    deleted. [Fc03_residual.lower_source] never produces an extraction and
    [compile_source]/[compile_artifact] funnel through it: every source
    refuses with the located KARD-SURFACE-RETIRED diagnostic naming the
    locked forward surface, so no older-surface artifact ships through any
    entry. The behavioural coverage (multisig residual evaluation, bounds)
    lives on the locked surface (locked route tests,
    test-karda-purpose-evidence). *)

let retired_span = "line 1, column 1-line 1, column 1"

let retired_needle = "retired FC03 canonical surface"

let contains_sub ~sub text =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  loop 0

let assert_error expected = function
  | Ok _ -> assert_failure ("expected " ^ expected)
  | Error error -> assert_equal expected error.T.code

let assert_retired ~label f =
  match f () with
  | Ok _ -> assert_failure (label ^ ": retired route must refuse")
  | Error error ->
      assert_equal ~msg:(label ^ ": code") "KARD-SURFACE-RETIRED"
        error.T.code;
      assert_equal ~msg:(label ^ ": span") retired_span
        (S.string_of_span error.T.span);
      assert_bool (label ^ ": message names the retired surface")
        (contains_sub ~sub:retired_needle error.T.message)

let source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let test_lower_source_refused _ =
  assert_retired ~label:"FC03 residual lower_source" (fun () ->
      F.lower_source ~guard_id:"fc03-signers" ~maximum:(Z.of_int 3) source)

let test_compile_source_refused _ =
  assert_retired ~label:"FC03 residual compile_source" (fun () ->
      F.compile_source ~path:"examples/karda/fc03.karda"
        ~guard_id:"fc03-signers" ~maximum:(Z.of_int 3)
        ~signers:[ "alice"; "bob" ] source)

let test_strict_guard_extraction _ =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok program ->
      (match T.fc03_schema ~guard_id:"fc03-signers"
               ~source:"tx.signatories length" ~maximum:(Z.of_int 3) () with
       | Error error -> assert_failure (T.string_of_schema_error error)
       | Ok schema ->
           (match T.validate_plan_program ~schema program with
            | Error error -> assert_failure (T.string_of_error error)
            | Ok checked ->
                (match I.lower checked with
                 | Error error -> assert_failure (T.string_of_error error)
                 | Ok plan ->
                     assert_error "KARD-E2213"
                       (F.extract ~guard_id:"wrong-guard" plan);
                     assert_error "KARD-E2213"
                       (F.extract ~maximum:(Z.of_int 2) plan))))

let suite =
  "karda fc03 residual" >::: [
    "lower_source refuses the retired canonical surface"
    >:: test_lower_source_refused;
    "compile_source refuses the retired canonical surface"
    >:: test_compile_source_refused;
    "strict guard extraction" >:: test_strict_guard_extraction;
  ]

let () = run_test_tt_main suite
