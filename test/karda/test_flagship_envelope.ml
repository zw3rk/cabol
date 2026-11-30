open OUnit2
open Cabol_karda

module E = Flagship_envelope
module F01 = Fc01_residual
module F03 = Fc03_residual
module F05 = Fc05_residual

(** ADDENDUM 12(3)(7) (lane 90 r30 B3): the older canonical surface is
    deleted. The residual [lower_source]/[compile_source] entries never
    produce a plan: every source refuses with the located
    KARD-SURFACE-RETIRED diagnostic naming the locked forward surface, so
    no older-surface artifact ships through any entry. The envelope
    decision coverage lives on the locked surface (locked route tests,
    test-karda-purpose-evidence); the source-map decoder below is
    route-independent and stays. *)

let retired_span = "line 1, column 1-line 1, column 1"

let contains ~needle haystack =
  let rec search index =
    index + String.length needle <= String.length haystack
    && (String.sub haystack index (String.length needle) = needle
        || search (index + 1))
  in
  search 0

let assert_retired ~label ~needle f =
  match f () with
  | Ok _ -> assert_failure (label ^ ": retired route must refuse")
  | Error error ->
      assert_equal ~msg:(label ^ ": code") "KARD-SURFACE-RETIRED"
        error.Karda.Typed.code;
      assert_equal ~msg:(label ^ ": span") retired_span
        (Karda.Syntax.string_of_span error.Karda.Typed.span);
      assert_bool (label ^ ": message names the retired surface")
        (contains ~needle error.Karda.Typed.message)

let source_fc01 =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let source_fc03 =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let source_fc05 =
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

let test_fc01_retired _ =
  assert_retired ~label:"FC01 residual lower_source"
    ~needle:"retired FC01 canonical surface" (fun () ->
      F01.lower_source ~guard_id:"fc01-envelope"
        ~source_guard:"fixture outputs" ~maximum:(Z.of_int 8) source_fc01)

let test_fc03_retired _ =
  assert_retired ~label:"FC03 residual compile_source"
    ~needle:"retired FC03 canonical surface" (fun () ->
      F03.compile_source ~path:"examples/karda/fc03-envelope.karda"
        ~guard_id:"fc03-envelope" ~maximum:(Z.of_int 3)
        ~signers:[ "alice"; "bob" ] source_fc03)

let test_fc05_retired _ =
  assert_retired ~label:"FC05 residual lower_source"
    ~needle:"retired FC05 canonical surface" (fun () ->
      F05.lower_source ~output_guard_id:"fc05-envelope-outputs"
        ~signer_guard_id:"fc05-envelope-signers"
        ~output_source:"tx.outputs length" ~signer_source:"tx.signatories length"
        ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8) source_fc05)

let source_map_json mappings =
  Printf.sprintf
    "{\"version\":3,\"file\":\"fixture.uplc\",\"sources\":[\"fixture.karda\"],\"names\":[],\"mappings\":%s}"
    (Yojson.Safe.to_string (`String mappings))

let assert_malformed_mapping mapping reason =
  match E.source_map_of_text (source_map_json mapping) with
  | E.Present _ -> assert_failure ("malformed mapping accepted: " ^ mapping)
  | E.Unavailable message ->
      assert_bool ("missing source-map reason " ^ reason)
        (contains ~needle:reason message)

let test_source_map_decoder_rejects_malformed _ =
  (match E.source_map_of_text (source_map_json "AAAA,;A") with
   | E.Present metrics -> assert_equal 2 metrics.mapping_segment_count
   | E.Unavailable reason -> assert_failure ("valid map rejected: " ^ reason));
  assert_malformed_mapping "/" "unterminated VLQ";
  assert_malformed_mapping "AA" "invalid field arity";
  assert_malformed_mapping (String.make 13 '/') "overflow";
  assert_malformed_mapping "!" "invalid Base64"

let suite =
  "karda flagship envelope" >::: [
    "FC01 residual refuses the retired canonical surface"
    >:: test_fc01_retired;
    "FC03 residual refuses the retired canonical surface"
    >:: test_fc03_retired;
    "FC05 residual refuses the retired canonical surface"
    >:: test_fc05_retired;
    "source map decoder rejects malformed maps"
    >:: test_source_map_decoder_rejects_malformed;
  ]

let () = run_test_tt_main suite
