open OUnit2
open Cabol_karda

module F01 = Fc01_residual
module F03 = Fc03_residual
module F05 = Fc05_residual
module T = Karda.Typed

(** ADDENDUM 12(3)(7) (lane 90 r30 B3): the older canonical surface is
    deleted. The residual [lower_source]/[compile_source] entries never
    produce a plan: every source refuses with the located
    KARD-SURFACE-RETIRED diagnostic naming the locked forward surface, so
    no older-surface artifact ships through any entry and no audit report
    can be built from the retired route. The audit-report coverage path
    ([Audit_plan] over built artifacts) is retained in the source for the
    flagship tooling route; its behavioural coverage lives on the locked
    surface (locked route tests, test-karda-purpose-evidence). *)

let retired_span = "line 1, column 1-line 1, column 1"

let contains_sub ~sub text =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  loop 0

let assert_retired ~label ~needle f =
  match f () with
  | Ok _ -> assert_failure (label ^ ": retired route must refuse")
  | Error error ->
      assert_equal ~msg:(label ^ ": code") "KARD-SURFACE-RETIRED"
        error.T.code;
      assert_equal ~msg:(label ^ ": span") retired_span
        (Karda.Syntax.string_of_span error.T.span);
      assert_bool (label ^ ": message names the retired surface")
        (contains_sub ~sub:needle error.T.message)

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
  assert_retired ~label:"FC01 audit lower_source"
    ~needle:"retired FC01 canonical surface" (fun () ->
      F01.lower_source ~guard_id:"k5-fc01-outputs"
        ~source_guard:"tx.outputs length" ~maximum:(Z.of_int 8) source_fc01)

let test_fc03_retired _ =
  assert_retired ~label:"FC03 audit lower_source"
    ~needle:"retired FC03 canonical surface" (fun () ->
      F03.lower_source ~guard_id:"k5-fc03-signers" ~maximum:(Z.of_int 8)
        source_fc03)

let test_fc05_retired _ =
  assert_retired ~label:"FC05 audit lower_source"
    ~needle:"retired FC05 canonical surface" (fun () ->
      F05.lower_source ~output_guard_id:"k5-fc05-outputs"
        ~signer_guard_id:"k5-fc05-signers" ~output_source:"tx.outputs length"
        ~signer_source:"tx.signatories length" ~output_maximum:(Z.of_int 8)
        ~signer_maximum:(Z.of_int 8) source_fc05)

let suite =
  "audit-plan" >::: [ "FC01 refuses the retired canonical surface"
                      >:: test_fc01_retired;
                      "FC03 refuses the retired canonical surface"
                      >:: test_fc03_retired;
                      "FC05 refuses the retired canonical surface"
                      >:: test_fc05_retired ]

let () = run_test_tt_main suite
