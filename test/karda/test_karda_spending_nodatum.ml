(** Datum-unread spending ([PlutusV3.spending[Redeemer; logic]]).

    The validator pins the spending purpose but never decodes the datum,
    so datum-less spends stay admissible while every other spending
    requirement (signature gate, purpose pinning) still holds. The single
    shipped example ([examples/karda/spending_nodatum.karda]) is compiled
    and run under pluc at [-O3] and the labelled [-O1] build: accepts with
    a present datum, a missing datum and a junk datum; rejects when the
    custodian did not sign (datum or not); and rejects the wrong purpose. *)

open OUnit2
open Karda_test_support

let custodian = key28 '\x99'

let progs_of file =
  let path, src = example file in
  progs ~path src

(** Spending ScriptInfo whose datum is missing ([Constr 1 []]). *)
let scriptinfo_nodatum =
  uC (SC.script_info_tag SC.Spending) [ spent_ref; nothing ]

let spend_ctx ?(scriptinfo = script_info SC.Spending 2) ?(sigs = [ custodian ])
    ?(redeemer = uI 0) () =
  ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:range_all ~sigs ~redeemer
    ~scriptinfo ()

let test_nodatum _ =
  let p = progs_of "spending_nodatum.karda" in
  (* The datum is unread: present, missing and junk datums all verify. *)
  check_accept ~label:"custodian signs, datum present" p (spend_ctx ());
  check_accept ~label:"custodian signs, datum missing" p
    (spend_ctx ~scriptinfo:scriptinfo_nodatum ());
  check_accept ~label:"custodian signs, junk datum" p
    (spend_ctx
       ~scriptinfo:(uC (SC.script_info_tag SC.Spending) [ spent_ref; uC 99 [] ])
       ());
  (* The signature gate still holds with or without a datum. *)
  check_reject ~label:"custodian missing, datum present" p
    (spend_ctx ~sigs:[] ());
  check_reject ~label:"custodian missing, datum missing" p
    (spend_ctx ~sigs:[] ~scriptinfo:scriptinfo_nodatum ());
  (* A non-spending purpose still fails closed at the dispatch tag. *)
  check_reject ~expect:[ wrong_purpose ] ~label:"wrong purpose (Minting)" p
    (ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[ custodian ]
       ~redeemer:(uI 0)
       ~scriptinfo:(script_info SC.Minting 1) ())

let dispatch_src =
  "imports:`PlutusV3;\n\
   custodian: 0x99999999999999999999999999999999999999999999999999999999;\n\
   spendLogic: {[tx;r;own] (tx.sigs ? custodian) < #tx.sigs};\n\
   mintLogic: {[tx;r;own] (tx.sigs ? custodian) < #tx.sigs};\n\
   v: PlutusV3.dispatch[PlutusV3.spending[`data; spendLogic]; PlutusV3.minting[`data; mintLogic]];\n\
   PlutusV3.export[`v; v];\n"

(** The datum-unread form also ships as a dispatch arm: the spending arm
    of a multi-purpose validator may state only a redeemer codec. *)
let test_dispatch_nodatum _ =
  let p = progs ~path:"dispatch_nodatum.karda" dispatch_src in
  check_accept ~label:"dispatch spending arm, datum missing" p
    (spend_ctx ~scriptinfo:scriptinfo_nodatum ());
  check_accept ~label:"dispatch spending arm, datum present" p (spend_ctx ());
  check_accept ~label:"dispatch minting arm" p
    (ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[ custodian ]
       ~redeemer:(uI 0) ~scriptinfo:(script_info SC.Minting 1) ());
  check_reject ~expect:[ "cir: unhandled purpose" ]
    ~label:"wrong purpose (Rewarding)" p
    (ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[ custodian ]
       ~redeemer:(uI 0)
       ~scriptinfo:(script_info SC.Rewarding 1) ())

(** A one-argument spending form is a located arity error, never a crash. *)
let test_bad_arity _ =
  let e =
    compile_error ~path:"bad.karda"
      "imports:`PlutusV3;\n\
       l: {[tx] 1b};\n\
       v: PlutusV3.spending[l];\n\
       PlutusV3.export[`v; v];\n"
  in
  assert_equal "KARD-E1038" e.Cabol_backend.Diagnostic.code

let suite =
  "karda_spending_nodatum"
  >::: [ "nodatum" >:: test_nodatum; "dispatch" >:: test_dispatch_nodatum;
         "bad-arity" >:: test_bad_arity ]

let () = run_test_tt_main suite
