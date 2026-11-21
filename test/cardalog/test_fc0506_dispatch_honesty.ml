(* Review follow-up (red-first, lane 91 r7): semantic honesty for the
   FC05/FC06 locked dispatches.
   R2-B1 (lane 91 r9, user decision 2026-11-17): the shipped FC05
   dispatch is the older-route program again; the locked rewrite lives
   on only as the test/cardalog/fixtures/fc05_locked_dispatch.clog
   fixture, which these FC05 cells run on.

   Every mutant is pinned at BASE strength or stronger:
   - a mutant the locked route refuses: artifact None, the exact
     diagnostic code, a non-empty message, a primary location and the
     filename (LD-D3/CLOG-E3077 fires for overlapping literal-tag
     heads; E3009/E3010/E3020 for miswired binders);
   - a mutant that legitimately compiles with changed meaning: the test
     is named *_differs (never *_refused), asserts the UPLC differs from
     canonical, and asserts verdicts DIFFER on named vectors;
   - the four reorder tests compare the reordered source to the
     canonical one again (bytes where the lowering is order-insensitive,
     verdicts on the full vector set where bytes legitimately differ).
   Env: CARDALOG_FC05_PORT / CARDALOG_FC06_PORT. *)

open OUnit2
open Cabol_backend

module M = Cabol_cardalog.Surface
module LL = Cabol_cardalog.Locked_lower
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let read_file path = In_channel.with_open_text path In_channel.input_all

let port_path env_var rel =
  match Sys.getenv_opt env_var with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let fc05_port =
  port_path "CARDALOG_FC05_PORT"
    "test/cardalog/fixtures/fc05_locked_dispatch.clog"

let fc06_port =
  port_path "CARDALOG_FC06_PORT"
    "examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog"

let replace_once ~needle ~replacement haystack =
  match
    try Some (Str.search_forward (Str.regexp_string needle) haystack 0)
    with Not_found -> None
  with
  | None -> assert_failure ("needle not found: " ^ needle)
  | Some at ->
      String.sub haystack 0 at ^ replacement
      ^ String.sub haystack (at + String.length needle)
          (String.length haystack - at - String.length needle)

(* Locked modules lower through Locked_lower; older sources keep the
   Surface library path. Surface.compile raises Invalid_argument on
   unparseable input, so both routes are total here. *)
let arts_of_source ~name source =
  try
    if Cabol_cardalog.Locked_surface.has_module_skeleton source then
      match LL.compile ~filename:name source with
      | Error _ -> None
      | Ok lowered -> lowered.LL.outcome.Compile.artifacts
    else (M.compile ~name source).Compile.artifacts
  with Invalid_argument _ -> None

let compile_arts ~name source =
  match arts_of_source ~name source with
  | None -> assert_failure (name ^ ": expected an artifact")
  | Some arts -> arts

(* BASE strength plus the exact code: no artifact, the exact diagnostic
   code, a non-empty message, a primary location and the filename the
   mutant was compiled under. *)
let assert_refused ~msg ~name ~code source =
  if Cabol_cardalog.Locked_surface.has_module_skeleton source then
    match LL.compile ~filename:name source with
    | Ok _ -> assert_failure (msg ^ ": expected no artifact")
    | Error error ->
        assert_equal ~msg:(msg ^ ": code") code error.LL.code;
        assert_bool (msg ^ ": message") (String.length error.LL.message > 0);
        let start = error.LL.span.Cabol_cardalog.Syntax.start_pos in
        assert_bool (msg ^ ": line")
          (start.Cabol_cardalog.Syntax.line > 0);
        assert_equal ~msg:(msg ^ ": filename") name
          start.Cabol_cardalog.Syntax.filename
  else
    let out = M.compile ~name source in
    (match out.Compile.artifacts with
    | Some _ -> assert_failure (msg ^ ": expected no artifact")
    | None -> (
        match out.Compile.diagnostics with
        | [] -> assert_failure (msg ^ ": expected a diagnostic")
        | d :: _ ->
            assert_equal ~msg:(msg ^ ": code") code d.Diagnostic.code;
            assert_bool (msg ^ ": message") (String.length d.Diagnostic.message > 0);
            (match d.Diagnostic.primary with
            | None -> assert_failure (msg ^ ": expected primary location")
            | Some loc ->
                assert_bool (msg ^ ": line") (loc.Diagnostic.line_start > 0);
                assert_equal ~msg:(msg ^ ": filename") name
                  loc.Diagnostic.filename)))

(* ---------- Vector builders (same contexts as the family suite) ---------- *)

let hex_bytes hex =
  let n = String.length hex in
  if n mod 2 <> 0 then assert_failure ("odd hex literal: " ^ hex);
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

let frozen_ben =
  hex_bytes "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let frozen_cust =
  hex_bytes "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

let frozen_seller =
  hex_bytes "a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6"

(* A Spending ScriptContext with Constr redeemer + Just-datum vault fields. *)
let vault_datum ~ben ~cust ~deadline ~minimum =
  U.Constr
    ( Z.zero,
      [ U.B (Bytes.of_string ben);
        U.B (Bytes.of_string cust);
        U.I (Z.of_int deadline);
        U.I (Z.of_int minimum) ] )

let spending_script_info datum =
  let open Cabol_common.Plutus_v3 in
  U.Constr
    ( Z.of_int ScriptInfo.spending_tag,
      [ U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ] );
        U.Constr (Z.of_int Maybe.just_tag, [ datum ]) ] )

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let open Cabol_common.Plutus_v3 in
      let fields =
        List.mapi
          (fun index field ->
            if index = TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let teaching_output ~pkh ~lovelace =
  F.data_teaching_txout ~address:pkh ~lovelace ()

let fc05_context ~redeemer ~signatories ~paid_to ~paid ~lower
    ?(ben = frozen_ben) ?(cust = frozen_cust) ?(deadline = 1000)
    ?(minimum = 40) () =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = ben })
  in
  let outs = [ teaching_output ~pkh:paid_to ~lovelace:paid ] in
  base
  |> with_outputs outs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:
         (spending_script_info
            (vault_datum ~ben ~cust ~deadline ~minimum))

let claim_redeemer = U.Constr (Z.zero, [])
let cancel_redeemer = U.Constr (Z.one, [])
let unknown_redeemer = U.Constr (Z.of_int 7, [])

(* FC06 locked dispatch contexts: datum keys are validated 28-byte keys
   and signatories carry the same bytes; the claim preimage is the
   family open-sesame vector; the deadline is the family 2000. *)
let fc06_seller = frozen_seller
let fc06_buyer = frozen_ben
let fc06_preimage = Bytes.of_string "open-sesame"
let fc06_hashlock = Cabol_common.Sha256.sha256_bytes fc06_preimage
let fc06_deadline = 2000

let fc06_datum =
  U.Constr
    ( Z.zero,
      [ U.B (Bytes.of_string fc06_seller); U.B (Bytes.of_string fc06_buyer);
        U.B fc06_hashlock; U.I (Z.of_int fc06_deadline) ] )

let fc06_claim_red = U.Constr (Z.zero, [ U.B fc06_preimage ])
let fc06_refund_red = U.Constr (Z.one, [])

let fc06_context ~redeemer ~signatories ~lower =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info fc06_datum)

(* A compiling mutant must differ from canonical on every named vector:
   the UPLC bytes differ and each vector's accept/reject verdict flips.
   Vectors are (label, data) pairs evaluated on both artifacts. *)
let assert_differs ~msg ~name ~port ~vectors mutant =
  let canonical = compile_arts ~name:(name ^ "-canonical") (read_file port) in
  let got = compile_arts ~name mutant in
  assert_bool (msg ^ ": UPLC differs from canonical")
    (not
       (String.equal canonical.Backend_artifacts.uplc_text
          got.Backend_artifacts.uplc_text));
  List.iter
    (fun (label, data) ->
      let canon_ok =
        E.is_unit_success (E.evaluate_validator_with_data canonical data)
      in
      let got_ok =
        E.is_unit_success (E.evaluate_validator_with_data got data)
      in
      assert_bool
        (Printf.sprintf "%s: %s differs (canonical=%b mutant=%b)" msg label
           canon_ok got_ok)
        (canon_ok <> got_ok))
    vectors

(* Reorder agreement: every vector's verdict agrees between the
   canonical and the reordered source. *)
let assert_reorder_agrees ~msg ~vectors canonical reordered =
  List.iter
    (fun (label, data) ->
      let canon_ok =
        E.is_unit_success (E.evaluate_validator_with_data canonical data)
      in
      let got_ok =
        E.is_unit_success (E.evaluate_validator_with_data reordered data)
      in
      assert_bool
        (Printf.sprintf "%s: %s agrees (canonical=%b reordered=%b)" msg label
           canon_ok got_ok)
        (canon_ok = got_ok))
    vectors

(* ---------- FC05 vector sets ---------- *)

let fc05_vectors () =
  [ ( "claim-ok",
      fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
        ~paid_to:frozen_ben ~paid:45 ~lower:1000 () );
    ( "claim-cust-signs",
      fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_cust ]
        ~paid_to:frozen_ben ~paid:45 ~lower:1000 () );
    ( "cust-paid-ben-signs",
      fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
        ~paid_to:frozen_cust ~paid:45 ~lower:1000 () );
    ( "cust-paid-cust-signs",
      fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_cust ]
        ~paid_to:frozen_cust ~paid:45 ~lower:1000 () );
    ( "claim-underpaid",
      fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
        ~paid_to:frozen_ben ~paid:5 ~lower:1000 () );
    ( "claim-early",
      fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
        ~paid_to:frozen_ben ~paid:45 ~lower:999 () );
    ( "cancel-ok",
      fc05_context ~redeemer:cancel_redeemer ~signatories:[ frozen_cust ]
        ~paid_to:frozen_ben ~paid:0 ~lower:0 () );
    ( "cancel-ben-signs",
      fc05_context ~redeemer:cancel_redeemer ~signatories:[ frozen_ben ]
        ~paid_to:frozen_ben ~paid:0 ~lower:0 () );
    ( "unknown-tag",
      fc05_context ~redeemer:unknown_redeemer ~signatories:[ frozen_ben ]
        ~paid_to:frozen_ben ~paid:45 ~lower:1000 () ) ]

let fc05_named names =
  List.filter (fun (label, _) -> List.mem label names) (fc05_vectors ())

(* ---------- 1. FC05 source tags: swapped/retagged legs differ ---------- *)

let test_fc05_swapped_tags_differs _ =
  let source = read_file fc05_port in
  let swapped =
    source
    |> replace_once ~needle:"claim_tag(0)." ~replacement:"claim_tag(1)."
    |> replace_once ~needle:"cancel_tag(1)." ~replacement:"cancel_tag(0)."
  in
  assert_differs ~msg:"FC05 swapped tags" ~name:"fc05-swapped.clog"
    ~port:fc05_port
    ~vectors:
      (fc05_named [ "claim-ok"; "claim-cust-signs"; "cancel-ok" ])
    swapped

let test_fc05_source_claim_tag_two_differs _ =
  let source = read_file fc05_port in
  let tagged =
    replace_once ~needle:"claim_tag(0)." ~replacement:"claim_tag(2)." source
  in
  assert_differs ~msg:"FC05 claim tag two" ~name:"fc05-tag2.clog"
    ~port:fc05_port ~vectors:(fc05_named [ "claim-ok" ]) tagged

(* Both legs fire on tag 0 with changed meaning: the custodian-signed
   tag-0 row now takes the cancel leg, and the tag-1 cancel row is dead. *)
let test_fc05_equal_tags_differs _ =
  let source = read_file fc05_port in
  let bad =
    replace_once ~needle:"cancel_tag(1)." ~replacement:"cancel_tag(0)." source
  in
  assert_differs ~msg:"FC05 equal tags" ~name:"fc05-equal-tags.clog"
    ~port:fc05_port
    ~vectors:(fc05_named [ "claim-cust-signs"; "cancel-ok" ])
    bad

(* ---------- 2. FC05 miswirings: two refuse, the rest differ ---------- *)

(* The sum value aliases the datum Minimum instead of a fresh per-row
   binder: the locked route refuses (CLG-11/LD-D3, CLOG-E3020). *)
let test_fc05_sum_amount_aliases_minimum_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"sum(tx_output(Beneficiary, Amount), Amount, Paid)"
      ~replacement:"sum(tx_output(Beneficiary, Minimum), Minimum, Paid)"
      source
  in
  assert_refused ~msg:"FC05 Sum Amount aliases Minimum"
    ~name:"fc05-sum-min-alias.clog" ~code:"CLOG-E3020" bad

(* The cancel-selection alias forces the custodian key variable into the
   integer tag position: the locked route refuses (CLOG-E3010). *)
let test_fc05_cancel_selection_aliases_custodian_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"selected_cancel(_Action, Redeemer)"
      ~replacement:"selected_cancel(Custodian, Redeemer)" source
  in
  assert_refused ~msg:"FC05 cancel selection aliases custodian"
    ~name:"fc05-cancel-sel-cust.clog" ~code:"CLOG-E3010" bad

let test_fc05_wrong_output_beneficiary_differs _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"sum(tx_output(Beneficiary, Amount), Amount, Paid)"
      ~replacement:"sum(tx_output(Custodian, Amount), Amount, Paid)" source
  in
  assert_differs ~msg:"FC05 wrong paid beneficiary"
    ~name:"fc05-wrong-ben.clog" ~port:fc05_port
    ~vectors:(fc05_named [ "cust-paid-ben-signs" ])
    bad

let test_fc05_wrong_head_result_differs _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"just(vault_datum(Beneficiary, _Custodian, Deadline, Minimum))"
      ~replacement:"just(vault_datum(_Beneficiary, Custodian, Deadline, Minimum))"
      source
  in
  assert_differs ~msg:"FC05 wrong head result" ~name:"fc05-wrong-head.clog"
    ~port:fc05_port
    ~vectors:(fc05_named [ "cust-paid-cust-signs" ])
    bad

let test_fc05_cancel_wrong_head_custodian_differs _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"just(vault_datum(_Beneficiary, Custodian, _Deadline, _Minimum))"
      ~replacement:"just(vault_datum(Custodian, Custodian, _Deadline, _Minimum))"
      source
  in
  assert_differs ~msg:"FC05 cancel wrong head"
    ~name:"fc05-cancel-head.clog" ~port:fc05_port
    ~vectors:(fc05_named [ "cancel-ok" ])
    bad

let test_fc05_claim_selection_aliases_deadline_differs _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"selected_claim(_Action, Redeemer)"
      ~replacement:"selected_claim(Deadline, Redeemer)" source
  in
  assert_differs ~msg:"FC05 claim selection aliases Deadline"
    ~name:"fc05-sel-deadline.clog" ~port:fc05_port
    ~vectors:(fc05_named [ "claim-ok" ])
    bad

let test_fc05_vault_ben_aliases_cust_differs _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"just(vault_datum(Beneficiary, _Custodian, Deadline, Minimum))"
      ~replacement:"just(vault_datum(Beneficiary, Beneficiary, Deadline, Minimum))"
      source
  in
  assert_differs ~msg:"FC05 vault Ben aliases Cust"
    ~name:"fc05-ben-cust.clog" ~port:fc05_port
    ~vectors:(fc05_named [ "claim-ok" ])
    bad

(* ---------- FC06 vector sets ---------- *)

let fc06_vectors () =
  let ctx = fc06_context in
  [ ("claim-ok", ctx ~redeemer:fc06_claim_red ~signatories:[ fc06_buyer ] ~lower:0);
    ( "claim-seller-signs",
      ctx ~redeemer:fc06_claim_red ~signatories:[ fc06_seller ] ~lower:0 );
    ( "claim-bad-preimage",
      ctx
        ~redeemer:(U.Constr (Z.zero, [ U.B (Bytes.of_string "guess") ]))
        ~signatories:[ fc06_buyer ] ~lower:0 );
    ( "refund-ok",
      ctx ~redeemer:fc06_refund_red ~signatories:[ fc06_seller ]
        ~lower:(fc06_deadline + 1) );
    ( "refund-at",
      ctx ~redeemer:fc06_refund_red ~signatories:[ fc06_seller ]
        ~lower:fc06_deadline );
    ( "refund-buyer-signs",
      ctx ~redeemer:fc06_refund_red ~signatories:[ fc06_buyer ]
        ~lower:(fc06_deadline + 1) );
    ( "unknown-tag",
      ctx
        ~redeemer:(U.Constr (Z.of_int 7, []))
        ~signatories:[ fc06_buyer ] ~lower:0 ) ]

let fc06_named names =
  List.filter (fun (label, _) -> List.mem label names) (fc06_vectors ())

(* ---------- 3. FC06 source tags: swapped/retagged legs differ ---------- *)

let test_fc06_swapped_tags_differs _ =
  let source = read_file fc06_port in
  let swapped =
    source
    |> replace_once ~needle:", _Deadline, 0) :-" ~replacement:", _Deadline, 1) :-"
    |> replace_once ~needle:", Deadline, 1) :-" ~replacement:", Deadline, 0) :-"
  in
  assert_differs ~msg:"FC06 swapped tags" ~name:"fc06-swapped.clog"
    ~port:fc06_port
    ~vectors:(fc06_named [ "claim-ok"; "refund-ok" ])
    swapped

let test_fc06_source_refund_tag_three_differs _ =
  let source = read_file fc06_port in
  let tagged =
    replace_once ~needle:", Deadline, 1) :-" ~replacement:", Deadline, 3) :-"
      source
  in
  assert_differs ~msg:"FC06 refund tag three" ~name:"fc06-tag3.clog"
    ~port:fc06_port ~vectors:(fc06_named [ "refund-ok" ]) tagged

(* Both dispatch legs on tag 0 overlap the semidet literal heads: LD-D3
   refuses (CLOG-E3077). *)
let test_fc06_equal_tags_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once ~needle:", Deadline, 1) :-" ~replacement:", Deadline, 0) :-"
      source
  in
  assert_refused ~msg:"FC06 equal tags" ~name:"fc06-equal-tags.clog"
    ~code:"CLOG-E3077" bad

(* ---------- 4. FC06 miswirings: four refuse, the rest differ ---------- *)

(* Wiring the claim body onto the refund tag overlaps the semidet
   dispatch heads, which LD-D3 refuses (CLOG-E3077). *)
let test_fc06_wrong_selection_wiring_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:"dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, _Deadline, 0) :-"
      ~replacement:"dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, _Deadline, 1) :-"
      source
  in
  assert_refused ~msg:"FC06 wrong selection wiring"
    ~name:"fc06-wrong-selection.clog" ~code:"CLOG-E3077" bad

(* Aliasing the claim leg's tag to the datum deadline overlaps the
   dispatch heads, which LD-D3 refuses (CLOG-E3077). *)
let test_fc06_claim_selection_aliases_deadline_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:"dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, _Deadline, 0) :-"
      ~replacement:"dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, Deadline, Deadline) :-"
      source
  in
  assert_refused ~msg:"FC06 claim selection aliases Deadline"
    ~name:"fc06-sel-deadline.clog" ~code:"CLOG-E3077" bad

(* Aliasing the refund leg's tag to the datum deadline overlaps the
   dispatch heads, which LD-D3 refuses (CLOG-E3077). *)
let test_fc06_refund_selection_aliases_deadline_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:"dispatch(TxInfo, Redeemer, Seller, _Buyer, _Hashlock, Deadline, 1) :-"
      ~replacement:"dispatch(TxInfo, Redeemer, Seller, _Buyer, _Hashlock, Deadline, Deadline) :-"
      source
  in
  assert_refused ~msg:"FC06 refund selection aliases Deadline"
    ~name:"fc06-refund-sel-deadline.clog" ~code:"CLOG-E3077" bad

(* Unifying the entry head's seller and buyer positions leaves the
   dispatch's seller argument unbound: the locked route refuses
   (CLOG-E3009). *)
let test_fc06_wrong_head_seller_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:"just(htlc_datum(Seller, Buyer, Hashlock, Deadline))"
      ~replacement:"just(htlc_datum(Buyer, Buyer, Hashlock, Deadline))"
      source
  in
  assert_refused ~msg:"FC06 wrong head seller"
    ~name:"fc06-wrong-seller.clog" ~code:"CLOG-E3009" bad

let test_fc06_wrong_hash_operands_differs _ =
  let source = read_file fc06_port in
  let bad =
    replace_once ~needle:"sha256_eq(Preimage, Hashlock)"
      ~replacement:"sha256_eq(Hashlock, Preimage)" source
  in
  assert_differs ~msg:"FC06 wrong hash operands"
    ~name:"fc06-wrong-hash.clog" ~port:fc06_port
    ~vectors:(fc06_named [ "claim-ok" ])
    bad

let test_fc06_wrong_head_buyer_differs _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:"just(htlc_datum(Seller, Buyer, Hashlock, Deadline))"
      ~replacement:"just(htlc_datum(Buyer, Seller, Hashlock, Deadline))"
      source
  in
  assert_differs ~msg:"FC06 wrong head buyer" ~name:"fc06-wrong-buyer.clog"
    ~port:fc06_port
    ~vectors:(fc06_named [ "claim-ok"; "claim-seller-signs" ])
    bad

let test_fc06_preimage_aliases_hashlock_differs _ =
  let source = read_file fc06_port in
  let bad =
    source
    |> replace_once ~needle:"redeemer_field_bytes(Redeemer, 0, Preimage)"
         ~replacement:"redeemer_field_bytes(Redeemer, 0, Hashlock)"
    |> replace_once ~needle:"sha256_eq(Preimage, Hashlock)"
         ~replacement:"sha256_eq(Hashlock, Hashlock)"
  in
  assert_differs ~msg:"FC06 Preimage aliases Hashlock"
    ~name:"fc06-preimage-hashlock.clog" ~port:fc06_port
    ~vectors:(fc06_named [ "claim-ok" ])
    bad

let test_fc06_refund_ben_aliases_seller_differs _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:"dispatch(TxInfo, Redeemer, Seller, _Buyer, _Hashlock, Deadline, 1) :-"
      ~replacement:"dispatch(TxInfo, Redeemer, Seller, Seller, _Hashlock, Deadline, 1) :-"
      source
  in
  assert_differs ~msg:"FC06 refund Buyer aliases Seller"
    ~name:"fc06-refund-buyer-seller.clog" ~port:fc06_port
    ~vectors:(fc06_named [ "refund-ok" ])
    bad

(* ---------- 5. Reordered sources compare to the canonical one ---------- *)

(* Fact order is invisible to the lowering: byte-identical UPLC. *)
let test_fc05_reordered_facts_byte_identical _ =
  let source = read_file fc05_port in
  let reordered =
    replace_once ~needle:"claim_tag(0).\ncancel_tag(1)."
      ~replacement:"cancel_tag(1).\nclaim_tag(0)." source
  in
  (* N2 (r8): compile_arts fails on None, so a double refusal fails
     here instead of passing as None = None. *)
  let canonical =
    (compile_arts ~name:"fc05.clog" source).Backend_artifacts.uplc_text
  in
  let got =
    (compile_arts ~name:"fc05-reordered-facts.clog" reordered)
      .Backend_artifacts.uplc_text
  in
  assert_equal ~msg:"FC05 reordered facts give identical UPLC" canonical got

(* Clause order changes the lowering bytes, but verdicts agree on every
   vector of the battery. *)
let test_fc05_reordered_rules_agree _ =
  let source = read_file fc05_port in
  let claim_clause =
    "vault(\n    script_context(\n        TxInfo,\n        Redeemer,\n        spending_script(_TxOutRef,\n                        just(vault_datum(Beneficiary, _Custodian, Deadline, Minimum)))\n    )\n) :-\n    selected_claim(_Action, Redeemer),\n    tx_signer(TxInfo, Beneficiary),\n    sum(tx_output(Beneficiary, Amount), Amount, Paid),\n    Paid >= Minimum,\n    tx_validity_start(TxInfo, From),\n    From >= Deadline."
  in
  let cancel_clause =
    "vault(\n    script_context(\n        TxInfo,\n        Redeemer,\n        spending_script(_TxOutRef,\n                        just(vault_datum(_Beneficiary, Custodian, _Deadline, _Minimum)))\n    )\n) :-\n    selected_cancel(_Action, Redeemer),\n    tx_signer(TxInfo, Custodian)."
  in
  let reordered =
    replace_once ~needle:(claim_clause ^ "\n\n" ^ cancel_clause)
      ~replacement:(cancel_clause ^ "\n\n" ^ claim_clause) source
  in
  let canonical = compile_arts ~name:"fc05.clog" source in
  let got = compile_arts ~name:"fc05-reordered-rules.clog" reordered in
  assert_reorder_agrees ~msg:"FC05 reordered rules" ~vectors:(fc05_vectors ())
    canonical got

(* Directive order is invisible to the lowering: byte-identical UPLC. *)
let test_fc06_reordered_directives_byte_identical _ =
  let source = read_file fc06_port in
  let reordered =
    replace_once
      ~needle:":- argument(dispatch/7, 7, integer, in).\n:- determinism(dispatch/7, semidet)."
      ~replacement:":- determinism(dispatch/7, semidet).\n:- argument(dispatch/7, 7, integer, in)." source
  in
  (* N2 (r8): compile_arts fails on None, so a double refusal fails
     here instead of passing as None = None. *)
  let canonical =
    (compile_arts ~name:"fc06.clog" source).Backend_artifacts.uplc_text
  in
  let got =
    (compile_arts ~name:"fc06-reordered-directives.clog" reordered)
      .Backend_artifacts.uplc_text
  in
  assert_equal ~msg:"FC06 reordered directives give identical UPLC" canonical
    got

(* Leg order changes the lowering bytes, but verdicts agree on the full
   vector set. *)
let test_fc06_reordered_rules_agree _ =
  let source = read_file fc06_port in
  let claim_clause =
    "dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, _Deadline, 0) :-\n    not(has_claim_extra_field(Redeemer)),\n    redeemer_field_bytes(Redeemer, 0, Preimage),\n    sha256_eq(Preimage, Hashlock),\n    tx_signer(TxInfo, Buyer)."
  in
  let refund_clause =
    "dispatch(TxInfo, Redeemer, Seller, _Buyer, _Hashlock, Deadline, 1) :-\n    not(has_refund_field(Redeemer)),\n    tx_signer(TxInfo, Seller),\n    tx_validity_start(TxInfo, From),\n    From > Deadline."
  in
  let reordered =
    replace_once ~needle:(claim_clause ^ "\n\n" ^ refund_clause)
      ~replacement:(refund_clause ^ "\n\n" ^ claim_clause) source
  in
  let canonical = compile_arts ~name:"fc06.clog" source in
  let got = compile_arts ~name:"fc06-reordered-rules.clog" reordered in
  assert_reorder_agrees ~msg:"FC06 reordered rules" ~vectors:(fc06_vectors ())
    canonical got

let suite =
  "cardalog_fc0506_dispatch_honesty"
  >::: [ "fc05 swapped tags differ" >:: test_fc05_swapped_tags_differs;
         "fc05 claim tag two differs"
         >:: test_fc05_source_claim_tag_two_differs;
         "fc05 equal tags differs" >:: test_fc05_equal_tags_differs;
         "fc05 wrong output beneficiary differs"
         >:: test_fc05_wrong_output_beneficiary_differs;
         "fc05 Sum Amount aliases Minimum refused"
         >:: test_fc05_sum_amount_aliases_minimum_refused;
         "fc05 wrong head result differs"
         >:: test_fc05_wrong_head_result_differs;
         "fc05 cancel wrong head custodian differs"
         >:: test_fc05_cancel_wrong_head_custodian_differs;
         "fc05 claim selection aliases deadline differs"
         >:: test_fc05_claim_selection_aliases_deadline_differs;
         "fc05 vault Ben aliases Cust differs"
         >:: test_fc05_vault_ben_aliases_cust_differs;
         "fc05 cancel selection aliases custodian refused"
         >:: test_fc05_cancel_selection_aliases_custodian_refused;
         "fc06 swapped tags differ" >:: test_fc06_swapped_tags_differs;
         "fc06 refund tag three differs"
         >:: test_fc06_source_refund_tag_three_differs;
         "fc06 equal tags refused" >:: test_fc06_equal_tags_refused;
         "fc06 wrong hash operands differ"
         >:: test_fc06_wrong_hash_operands_differs;
         "fc06 wrong head buyer differs"
         >:: test_fc06_wrong_head_buyer_differs;
         "fc06 wrong head seller refused"
         >:: test_fc06_wrong_head_seller_refused;
         "fc06 wrong selection wiring refused"
         >:: test_fc06_wrong_selection_wiring_refused;
         "fc06 claim selection aliases deadline refused"
         >:: test_fc06_claim_selection_aliases_deadline_refused;
         "fc06 Preimage aliases Hashlock differs"
         >:: test_fc06_preimage_aliases_hashlock_differs;
         "fc06 refund Buyer aliases Seller differs"
         >:: test_fc06_refund_ben_aliases_seller_differs;
         "fc06 refund selection aliases deadline refused"
         >:: test_fc06_refund_selection_aliases_deadline_refused;
         "fc05 reordered facts byte identical"
         >:: test_fc05_reordered_facts_byte_identical;
         "fc05 reordered rules agree" >:: test_fc05_reordered_rules_agree;
         "fc06 reordered directives byte identical"
         >:: test_fc06_reordered_directives_byte_identical;
         "fc06 reordered rules agree" >:: test_fc06_reordered_rules_agree ]

let () = run_test_tt_main suite
