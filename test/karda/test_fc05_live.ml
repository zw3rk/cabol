open OUnit2
open Cabol_karda

module Live = Fc05_live
module S = Karda.Syntax
module T = Karda.Typed
module Types = Cabol_kernel.Types

(** ADDENDUM 12(3)(7) (lane 90 r30 B3): the older canonical surface is
    deleted. [Fc05_live.lower_source] never produces a plan: every source
    refuses with the located KARD-SURFACE-RETIRED diagnostic naming the
    locked forward surface, so no older-surface artifact ships through any
    entry. The behavioural coverage (vault claim/cancel evaluation, limits)
    lives on the locked surface (locked route tests,
    test-karda-purpose-evidence). *)

let retired_span = "line 1, column 1-line 1, column 1"

let retired_needle = "retired FC05 canonical surface"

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

let path = "test/karda/fc05_live.karda"

let output_guard_id = "fc05-live-outputs"

let signer_guard_id = "fc05-live-signers"

let specialization =
  { Live.beneficiary = Types.Pub_key_hash.of_string "fc05-live-beneficiary";
    custodian = Types.Pub_key_hash.of_string "fc05-live-custodian";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let canonical_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let lower source =
  Live.lower_source ~path ~output_guard_id ~signer_guard_id
    ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8)
    ~specialization source

let test_lower_source_refused _ctx =
  assert_retired ~label:"FC05 lower_source" (fun () ->
      lower canonical_source)

(** The Q7 hole shape: a 3-byte beneficiary refuses on the retired route
    too, never compiling to an artifact. *)
let test_short_beneficiary_refused _ctx =
  assert_retired ~label:"FC05 3-byte beneficiary" (fun () -> lower "ben")

let suite =
  "fc05 live"
  >::: [ "lower_source refuses the retired canonical surface"
         >:: test_lower_source_refused;
         "short keys refuse on the retired route"
         >:: test_short_beneficiary_refused ]

let () = run_test_tt_main suite
