(** GEN-2 — dispatch tags and datum layout from source.

    Redeemer Constr tags are the source [claim_tag] / [cancel_tag] integers.
    [claim_tag(2)] / [cancel_tag(3)] dispatch on Constr 2 / Constr 3; Constr 0
    is not Claim just because GEN-1 froze that tag.

    Datum Constr 0 field indices follow the declared product predicate's
    argument order (index = argument position). Uses map onto that layout:
    the datum argument passed to [tx_signatory] is the signer index; the
    argument compared with [tx_validity_lower] is the deadline index; the
    argument compared with the paid sum is the minimum index. English vault
    slots (beneficiary=0, custodian=1, deadline=2, minimum=3) are not
    compiler law. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let diagnostic_codes (out : Compile.compile_outcome) =
  String.concat " "
    (List.map (fun (d : Diagnostic.t) -> d.code) out.diagnostics)

let diagnostic_text (out : Compile.compile_outcome) =
  String.concat "; " (List.map Diagnostic.to_string out.diagnostics)

let compile_surface ~name source =
  try Surface.compile ~name source
  with Invalid_argument message ->
    {
      Compile.artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code:"CLOG-LC2-E-SHAPE" ~message
            ~origin:Diagnostic.Lowering ~language_id:"cardalog" ();
        ];
    }

let assert_not_shape ~label source =
  let out = compile_surface ~name:label source in
  assert_bool (label ^ ": must not refuse as CLOG-LC2-E-SHAPE")
    (not (includes (diagnostic_codes out) "CLOG-LC2-E-SHAPE"));
  out

let assert_arts ~label source =
  let out = assert_not_shape ~label source in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: " ^ diagnostic_codes out ^ " "
       ^ diagnostic_text out)

let assert_refused ~label source =
  let out = compile_surface ~name:label source in
  assert_equal ~msg:(label ^ " surface publishes no artifact") None
    out.Compile.artifacts;
  assert_bool (label ^ ": must not refuse as CLOG-LC2-E-SHAPE")
    (not (includes (diagnostic_codes out) "CLOG-LC2-E-SHAPE"));
  assert_bool (label ^ ": must not lower a named vault residual")
    (not (includes (diagnostic_text out) "try_fc05_claim_exact"));
  out

(* Spending ScriptContext with Constr redeemer + Just-datum fields. *)
let spending_script_info datum =
  let open Cabol_common.Plutus_v3 in
  U.Constr
    ( Z.of_int ScriptInfo.spending_tag,
      [
        U.Constr
          (Z.zero, [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ]);
        U.Constr (Z.of_int Maybe.just_tag, [ datum ]);
      ] )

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

let dispatch_context ~redeemer ~signatories ~outputs ~lower ~datum () =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         {
           tx_id = "tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "unused";
         })
  in
  let outs =
    List.map (fun (pkh, lovelace) -> teaching_output ~pkh ~lovelace) outputs
  in
  base
  |> with_outputs outs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let constr_tag tag = U.Constr (Z.of_int tag, [])

let eval_ok arts data =
  Eval_reference.is_unit_success
    (Eval_reference.evaluate_validator_with_data arts data)

let eval_fail arts data =
  Eval_reference.is_failure
    (Eval_reference.evaluate_validator_with_data arts data)

(* Two-field user product: argument 0 = owner (bytes), argument 1 = unlock
   (int). Tags 2/3 are source integers, not a compiler Claim=0 table. *)
let owner_unlock_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred claim_tag(integer::in) is semidet.\n\
   pred cancel_tag(integer::in) is semidet.\n\
   pred box_datum(payment_key_hash::out, integer::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred selected_claim(integer::out) is semidet.\n\
   pred selected_cancel(integer::out) is semidet.\n\
   pred go(integer::out) is semidet.\n\
   pred stop(payment_key_hash::out) is semidet.\n\
   \n\
   claim_tag(2).\n\
   cancel_tag(3).\n\
   \n\
   selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
   selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
   go(Lower) :- selected_claim(Action), box_datum(Owner, Unlock), \
   tx_signatory(Owner), tx_validity_lower(Lower), Lower >= Unlock.\n\
   stop(Pkh) :- selected_cancel(Action), box_datum(Pkh, Unlock), \
   tx_signatory(Pkh).\n"

(* Reordered two-field product: argument 0 = unlock (int), argument 1 = owner
   (bytes). Hardcoded vault slots 0=bytes/2=int would mis-decode this. *)
let unlock_owner_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred claim_tag(integer::in) is semidet.\n\
   pred cancel_tag(integer::in) is semidet.\n\
   pred chest_datum(integer::out, payment_key_hash::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred selected_claim(integer::out) is semidet.\n\
   pred selected_cancel(integer::out) is semidet.\n\
   pred go(integer::out) is semidet.\n\
   pred stop(payment_key_hash::out) is semidet.\n\
   \n\
   claim_tag(4).\n\
   cancel_tag(5).\n\
   \n\
   selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
   selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
   go(Lower) :- selected_claim(Action), chest_datum(Unlock, Owner), \
   tx_signatory(Owner), tx_validity_lower(Lower), Lower >= Unlock.\n\
   stop(Pkh) :- selected_cancel(Action), chest_datum(Unlock, Pkh), \
   tx_signatory(Pkh).\n"

(* Four-field user names in declared order: owner, guardian, unlock, floor.
   Claim uses owner/unlock/floor; cancel uses guardian. Tags 2/3. *)
let owner_guardian_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred claim_tag(integer::in) is semidet.\n\
   pred cancel_tag(integer::in) is semidet.\n\
   pred box_datum(payment_key_hash::out, payment_key_hash::out, integer::out, \
   integer::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred selected_claim(integer::out) is semidet.\n\
   pred selected_cancel(integer::out) is semidet.\n\
   pred go(integer::out, integer::out) is semidet.\n\
   pred stop(payment_key_hash::out) is semidet.\n\
   \n\
   claim_tag(2).\n\
   cancel_tag(3).\n\
   \n\
   selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
   selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
   go(Paid, Lower) :- selected_claim(Action), box_datum(Owner, Guardian, \
   Unlock, Floor), tx_signatory(Owner), sum(tx_output(Owner, Amount), Amount, \
   Paid), Paid >= Floor, tx_validity_lower(Lower), Lower >= Unlock.\n\
   stop(Pkh) :- selected_cancel(Action), box_datum(Owner, Pkh, Unlock, Floor), \
   tx_signatory(Pkh).\n"

(* Existing vault ABI declared in source — not compiler law. *)
let vault_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred claim_tag(integer::in) is semidet.\n\
   pred cancel_tag(integer::in) is semidet.\n\
   pred vault_datum(payment_key_hash::out, payment_key_hash::out, integer::out, \
   integer::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred selected_claim(integer::out) is semidet.\n\
   pred selected_cancel(integer::out) is semidet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   pred fc05_cancel(payment_key_hash::out) is semidet.\n\
   \n\
   claim_tag(0).\n\
   cancel_tag(1).\n\
   \n\
   selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
   selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
   fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, Cust, \
   Deadline, Minimum), tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, \
   Paid), Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline.\n\
   fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, Deadline, \
   Minimum), tx_signatory(Pkh).\n"

let extra_predicate_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred claim_tag(integer::in) is semidet.\n\
   pred cancel_tag(integer::in) is semidet.\n\
   pred box_datum(payment_key_hash::out, integer::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred selected_claim(integer::out) is semidet.\n\
   pred selected_cancel(integer::out) is semidet.\n\
   pred go(integer::out) is semidet.\n\
   pred stop(payment_key_hash::out) is semidet.\n\
   pred ghost(integer::in) is semidet.\n\
   \n\
   claim_tag(2).\n\
   cancel_tag(3).\n\
   ghost(1).\n\
   \n\
   selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
   selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
   go(Lower) :- selected_claim(Action), box_datum(Owner, Unlock), \
   tx_signatory(Owner), tx_validity_lower(Lower), Lower >= Unlock.\n\
   stop(Pkh) :- selected_cancel(Action), box_datum(Pkh, Unlock), \
   tx_signatory(Pkh).\n"

let unplaceable_field_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred claim_tag(integer::in) is semidet.\n\
   pred cancel_tag(integer::in) is semidet.\n\
   pred box_datum(payment_key_hash::out, integer::out, string::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred selected_claim(integer::out) is semidet.\n\
   pred selected_cancel(integer::out) is semidet.\n\
   pred go(integer::out) is semidet.\n\
   pred stop(payment_key_hash::out) is semidet.\n\
   \n\
   claim_tag(2).\n\
   cancel_tag(3).\n\
   \n\
   selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
   selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
   go(Lower) :- selected_claim(Action), box_datum(Owner, Unlock, Ghost), \
   tx_signatory(Owner), tx_validity_lower(Lower), Lower >= Unlock.\n\
   stop(Pkh) :- selected_cancel(Action), box_datum(Pkh, Unlock, Ghost), \
   tx_signatory(Pkh).\n"

let equal_tags_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred claim_tag(integer::in) is semidet.\n\
   pred cancel_tag(integer::in) is semidet.\n\
   pred box_datum(payment_key_hash::out, integer::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred selected_claim(integer::out) is semidet.\n\
   pred selected_cancel(integer::out) is semidet.\n\
   pred go(integer::out) is semidet.\n\
   pred stop(payment_key_hash::out) is semidet.\n\
   \n\
   claim_tag(2).\n\
   cancel_tag(2).\n\
   \n\
   selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
   selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
   go(Lower) :- selected_claim(Action), box_datum(Owner, Unlock), \
   tx_signatory(Owner), tx_validity_lower(Lower), Lower >= Unlock.\n\
   stop(Pkh) :- selected_cancel(Action), box_datum(Pkh, Unlock), \
   tx_signatory(Pkh).\n"

let owner_unlock_datum ~owner ~unlock =
  U.Constr
    (Z.zero, [ U.B (Bytes.of_string owner); U.I (Z.of_int unlock) ])

let unlock_owner_datum ~unlock ~owner =
  U.Constr
    (Z.zero, [ U.I (Z.of_int unlock); U.B (Bytes.of_string owner) ])

let four_field_datum ~owner ~guardian ~unlock ~floor =
  U.Constr
    ( Z.zero,
      [
        U.B (Bytes.of_string owner);
        U.B (Bytes.of_string guardian);
        U.I (Z.of_int unlock);
        U.I (Z.of_int floor);
      ] )

let test_owner_unlock_uses_source_tags_and_declared_order _ =
  let arts = assert_arts ~label:"owner-unlock" owner_unlock_source in
  let datum = owner_unlock_datum ~owner:"owner" ~unlock:1000 in
  let ctx ~tag ~signatories ~lower =
    dispatch_context ~redeemer:(constr_tag tag) ~signatories ~outputs:[] ~lower
      ~datum ()
  in
  assert_bool "claim_tag(2) + owner signer + time >= unlock accepts"
    (eval_ok arts (ctx ~tag:2 ~signatories:[ "owner" ] ~lower:1000));
  assert_bool "Constr 0 is not frozen Claim"
    (eval_fail arts (ctx ~tag:0 ~signatories:[ "owner" ] ~lower:1000));
  assert_bool "claim_tag(2) with early validity rejects"
    (eval_fail arts (ctx ~tag:2 ~signatories:[ "owner" ] ~lower:999));
  assert_bool "claim_tag(2) with the wrong signer rejects"
    (eval_fail arts (ctx ~tag:2 ~signatories:[ "other" ] ~lower:1000));
  assert_bool "cancel_tag(3) + owner signer accepts"
    (eval_ok arts (ctx ~tag:3 ~signatories:[ "owner" ] ~lower:0));
  assert_bool "Constr 1 is not frozen Cancel"
    (eval_fail arts (ctx ~tag:1 ~signatories:[ "owner" ] ~lower:0))

let test_reordered_unlock_owner_uses_argument_positions _ =
  let arts = assert_arts ~label:"unlock-owner" unlock_owner_source in
  let datum = unlock_owner_datum ~unlock:50 ~owner:"owner" in
  let ctx ~tag ~signatories ~lower =
    dispatch_context ~redeemer:(constr_tag tag) ~signatories ~outputs:[] ~lower
      ~datum ()
  in
  assert_bool "reordered claim_tag(4): signer is argument 1, unlock is 0"
    (eval_ok arts (ctx ~tag:4 ~signatories:[ "owner" ] ~lower:50));
  assert_bool "reordered layout does not treat Constr 0 as Claim"
    (eval_fail arts (ctx ~tag:0 ~signatories:[ "owner" ] ~lower:50));
  assert_bool "reordered claim rejects early validity"
    (eval_fail arts (ctx ~tag:4 ~signatories:[ "owner" ] ~lower:49));
  assert_bool "reordered cancel_tag(5) uses argument 1 as signer"
    (eval_ok arts (ctx ~tag:5 ~signatories:[ "owner" ] ~lower:0))

let test_four_field_user_names_compile _ =
  let arts = assert_arts ~label:"owner-guardian" owner_guardian_source in
  let datum =
    four_field_datum ~owner:"owner" ~guardian:"guardian" ~unlock:1000 ~floor:40
  in
  let ctx ~tag ~signatories ~outputs ~lower =
    dispatch_context ~redeemer:(constr_tag tag) ~signatories ~outputs ~lower
      ~datum ()
  in
  assert_bool "four-field claim_tag(2) + owner + paid + time accepts"
    (eval_ok arts
       (ctx ~tag:2 ~signatories:[ "owner" ]
          ~outputs:[ ("owner", 20); ("owner", 25) ]
          ~lower:1000));
  assert_bool "four-field Constr 0 is not Claim"
    (eval_fail arts
       (ctx ~tag:0 ~signatories:[ "owner" ]
          ~outputs:[ ("owner", 20); ("owner", 25) ]
          ~lower:1000));
  assert_bool "four-field claim rejects guardian as the claim signer"
    (eval_fail arts
       (ctx ~tag:2 ~signatories:[ "guardian" ]
          ~outputs:[ ("owner", 20); ("owner", 25) ]
          ~lower:1000));
  assert_bool "four-field cancel_tag(3) uses guardian (argument 1)"
    (eval_ok arts
       (ctx ~tag:3 ~signatories:[ "guardian" ] ~outputs:[] ~lower:0));
  assert_bool "four-field cancel rejects the owner"
    (eval_fail arts (ctx ~tag:3 ~signatories:[ "owner" ] ~outputs:[] ~lower:0))

let test_vault_datum_zero_one_still_compiles _ =
  let arts = assert_arts ~label:"vault-abi" vault_source in
  let datum =
    four_field_datum ~owner:"ben" ~guardian:"cust" ~unlock:1000 ~floor:40
  in
  let ctx ~tag ~signatories ~outputs ~lower =
    dispatch_context ~redeemer:(constr_tag tag) ~signatories ~outputs ~lower
      ~datum ()
  in
  assert_bool "declared vault claim_tag(0) still accepts"
    (eval_ok arts
       (ctx ~tag:0 ~signatories:[ "ben" ]
          ~outputs:[ ("ben", 20); ("ben", 25) ]
          ~lower:1000));
  assert_bool "declared vault cancel_tag(1) still accepts"
    (eval_ok arts (ctx ~tag:1 ~signatories:[ "cust" ] ~outputs:[] ~lower:0));
  assert_bool "declared vault unknown tag still rejects"
    (eval_fail arts
       (ctx ~tag:2 ~signatories:[ "ben" ]
          ~outputs:[ ("ben", 20); ("ben", 25) ]
          ~lower:1000))

let test_extra_unexplained_predicates_fail_closed _ =
  let extra = assert_refused ~label:"extra-ghost" extra_predicate_source in
  assert_bool "extra predicate is a located dispatch refusal"
    (String.length (diagnostic_text extra) > 0);
  let unplaceable =
    assert_refused ~label:"unplaceable-field" unplaceable_field_source
  in
  assert_bool "unplaceable extra datum field is a located dispatch refusal"
    (String.length (diagnostic_text unplaceable) > 0)

let test_equal_tags_fail_closed _ =
  let out = assert_refused ~label:"equal-tags" equal_tags_source in
  assert_bool "equal claim/cancel tags mention distinct-tag law"
    (includes (String.lowercase_ascii (diagnostic_text out)) "distinct"
    || includes (diagnostic_codes out) "CLOG-E2773")

let () =
  run_test_tt_main
    ("GEN-2 datum records"
    >::: [
           "owner/unlock + claim_tag(2)/cancel_tag(3) uses source tags and \
            declared field order"
           >:: test_owner_unlock_uses_source_tags_and_declared_order;
           "reordered unlock/owner product uses argument positions, not vault \
            slots"
           >:: test_reordered_unlock_owner_uses_argument_positions;
           "owner/guardian/unlock/floor four-field product compiles"
           >:: test_four_field_user_names_compile;
           "claim_tag(0)/cancel_tag(1)/vault_datum still compiles"
           >:: test_vault_datum_zero_one_still_compiles;
           "unknown extra datum field / unexplained extra predicate fail closed"
           >:: test_extra_unexplained_predicates_fail_closed;
           "equal claim/cancel tags fail closed" >:: test_equal_tags_fail_closed;
         ])
