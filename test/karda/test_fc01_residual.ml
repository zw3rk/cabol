open OUnit2
open Cabol_karda

module M = Fc01_residual
module S = Karda.Syntax
module T = Karda.Typed

(** ADDENDUM 12(3)(7) (lane 90 r30 B3): the older canonical surface is
    deleted. [Fc01_residual.lower_source] never produces a checked plan:
    every source refuses with the located KARD-SURFACE-RETIRED diagnostic
    naming the locked forward surface, so no older-surface artifact ships
    through any entry. The behavioural coverage (vesting residual
    evaluation, bounds) lives on the locked surface (locked route tests,
    test-karda-purpose-evidence). *)

let retired_span = "line 1, column 1-line 1, column 1"

let retired_needle = "retired FC01 canonical surface"

let contains_sub ~sub text =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  loop 0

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
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let lower_source () =
  M.lower_source ~guard_id:"fc01-test" ~source_guard:"fixture outputs"
    ~maximum:(Z.of_int 8) source

let test_lower_source_refused _ =
  assert_retired ~label:"FC01 residual lower_source" lower_source

let test_bound_refused _ =
  assert_retired ~label:"FC01 residual negative maximum" (fun () ->
      M.lower_source ~guard_id:"fc01-test" ~source_guard:"fixture outputs"
        ~maximum:(Z.of_int (-1)) source)

let suite =
  "fc01 residual"
  >::: [ "lower_source refuses the retired canonical surface"
         >:: test_lower_source_refused;
         "bounds refuse on the retired route" >:: test_bound_refused ]

let () = run_test_tt_main suite
