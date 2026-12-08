(** Wave 3d-3 sweep helper tests (author batch b6): [TO_DATA(x)], the plain
    [Data] encoding of a typed value. Every program compiles at [-O3] and at
    [-O1] (labelled) and runs under the pinned [pluc]. *)

open OUnit2
open Ab_support

let wrap body =
  "CONTRACT T\nTARGET Cardano.PlutusV3\n" ^ body ^ "\nEND CONTRACT\n"

let range_any = interval (bound neginf true) (bound posinf true)

let spend ?(inputs = [ spent_input ]) ?(outputs = []) ?(datum = uI 0)
    ?(redeemer = uI 0) ?redeemers () =
  ctx_of ~inputs ~outputs ~range:range_any ~sigs:[] ~redeemer ?redeemers
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

(* The redeemer is a TxOutRef-like Data; the tx redeemers map is keyed by
   the ScriptPurpose Spend(ref) = Constr 1 [ref], built with TO_DATA. *)
let to_data_src =
  wrap
    {|
TYPE SpendPurpose CONSTR 1
  Ref AS Data
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Ref AS Data = Ctx.Redeemer
  REQUIRE TO_DATA(Ref) = Ref
  SELECT CASE TX_REDEEMER_OF(Ctx, TO_DATA(SpendPurpose(Ref)))
    CASE Some(R)
      REQUIRE UN_I_DATA(R) = 7
    CASE None
      REJECT "no redeemer for the spend purpose"
  END SELECT
  ACCEPT
END VALIDATOR|}

let test_to_data _ =
  let p = progs ~filename:"todata.abas" to_data_src in
  let r = uC 0 [ uB (Bytes.make 32 'A'); uI 3 ] in
  let key = uC 1 [ r ] in
  let other = uC 1 [ uC 0 [ uB (Bytes.make 32 'A'); uI 4 ] ] in
  check_accept ~label:"to_data spend purpose hit" p
    (spend ~redeemer:r ~redeemers:[ (key, uI 7) ] ());
  check_reject ~label:"to_data wrong redeemer value" p
    (spend ~redeemer:r ~redeemers:[ (key, uI 8) ] ());
  check_reject ~label:"to_data other purpose key" p
    (spend ~redeemer:r ~redeemers:[ (other, uI 7) ] ());
  check_reject ~label:"to_data empty redeemers" p (spend ~redeemer:r ())

let suite = "adabasic_w3d3_b6" >::: [ "to-data" >:: test_to_data ]
let () = run_test_tt_main suite
