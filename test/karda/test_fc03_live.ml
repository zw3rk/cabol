open OUnit2
open Cabol_karda

module Live = Fc03_live
module S = Karda.Syntax
module T = Karda.Typed

(** ADDENDUM 12(3)(7) (lane 90 r30 B3): the older canonical surface is
    deleted. [Fc03_live.lower_source] never produces a plan: every source
    refuses with the located KARD-SURFACE-RETIRED diagnostic naming the
    locked forward surface, so no older-surface artifact ships through any
    entry. The behavioural coverage (2-of-3 signer evaluation, limits)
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

let path = "test/karda/fc03_live.karda"

let guard_id = "fc03-live-signers"

let maximum = Z.of_int 8

let canonical_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let test_lower_source_refused _ctx =
  assert_retired ~label:"FC03 lower_source" (fun () ->
      Live.lower_source ~path ~guard_id ~maximum canonical_source)

(** The Q7 hole shape: 5-byte signer keys refuse on the retired route too,
    never compiling to an artifact. *)
let short_key_source =
  "authorized: [\"alice\"; \"bob\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let test_short_key_refused _ctx =
  assert_retired ~label:"FC03 short signer key" (fun () ->
      Live.lower_source ~path ~guard_id ~maximum short_key_source)

let suite =
  "fc03 live"
  >::: [ "lower_source refuses the retired canonical surface"
         >:: test_lower_source_refused;
         "short signer keys refuse on the retired route"
         >:: test_short_key_refused ]

let () = run_test_tt_main suite
