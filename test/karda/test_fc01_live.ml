open OUnit2
open Cabol_karda

module Live = Fc01_live
module S = Karda.Syntax
module T = Karda.Typed
module Types = Cabol_kernel.Types

(** ADDENDUM 12(3)(7) (lane 90 r30 B3): the older canonical surface is
    deleted. [Fc01_live.lower_source] never produces a plan: every source
    refuses with the located KARD-SURFACE-RETIRED diagnostic naming the
    locked forward surface, so no older-surface artifact ships through any
    entry. The behavioural coverage (vesting evaluation, limits) lives on
    the locked surface (locked route tests, test-karda-purpose-evidence). *)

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

let path = "test/karda/fc01_live.karda"

let guard_id = "fc01-live-outputs"

let specialization =
  { Live.beneficiary = Types.Pub_key_hash.of_string "fc01-target";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let canonical_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let test_lower_source_refused _ctx =
  assert_retired ~label:"FC01 lower_source" (fun () ->
      Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 8)
        ~specialization canonical_source)

let test_bound_refused _ctx =
  assert_retired ~label:"FC01 out-of-range maximum" (fun () ->
      Live.lower_source ~path ~guard_id ~maximum:(Z.of_int (-1))
        ~specialization canonical_source)

let suite =
  "fc01 live"
  >::: [ "lower_source refuses the retired canonical surface"
         >:: test_lower_source_refused;
         "bounds refuse on the retired route" >:: test_bound_refused ]

let () = run_test_tt_main suite
