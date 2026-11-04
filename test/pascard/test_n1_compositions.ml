(* N1 — Sanctioned compositions of sanctioned legs (user decision
   2026-11-03): flat signer-plus-validity bodies and minting-case signer
   legs compile on the shared composition path with the same checks as
   the pre-existing arms. Validity-only flat bodies, validity under a
   minting purpose, and paid legs in a flat body stay refused. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic
module Pv3 = Cabol_common.Plutus_v3

let compile src = Cabol_pascard.Pascard.compile_source src

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let compile_ok label src =
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: " ^ diagnostics_text
           out.Cabol_backend.Compile.diagnostics)

let error_codes out =
  List.filter_map
    (fun (d : Diag.t) ->
      if d.Diag.severity = Diag.Error then Some d.Diag.code else None)
    out.Cabol_backend.Compile.diagnostics

let assert_refused ~label ~code src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  assert_bool
    (label ^ ": must refuse with " ^ code ^ ": "
    ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (List.exists (String.equal code) (error_codes out))

let data_i n = U.I (Z.of_int n)
let data_b s = U.B (Bytes.of_string s)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

let decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let spending_data ~signatories ~validity_lower =
  Fx.to_script_context_data ~output_addrs:[] ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "n1-compositions"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "ben" })

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let flat_ctx ~redeemer ~datum ~signatories ~validity_lower =
  spending_data ~signatories ~validity_lower
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

(* CU-041 shape: flat SignedBy(Datum) + strict StartsAfter(Datum). *)
let vesting_flat_source =
  {|program VestingFlat;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  lockUntil: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAfter(Datum.lockUntil);
  accept
end.|}

(* CU-154 shape: one signer plus two inclusive validity legs. *)
let tranches_flat_source =
  {|program TranchesFlat;
params Context
purpose spending
type VestingParamsDatum record
  tranche1Date: Integer;
  tranche1Amount: Integer;
  tranche2Date: Integer;
  tranche2Amount: Integer;
  owner: PaymentKeyHash;
end;
begin
  require Context.Tx.SignedBy(Datum.owner);
  require Context.Validity.StartsAtOrAfter(Datum.tranche1Date);
  require Context.Validity.StartsAtOrAfter(Datum.tranche2Date);
  accept
end.|}

(* Declared-const (literal-resolving) operands on the flat path. *)
let lit_flat_source manager_hex =
  Printf.sprintf
    {|program LitFlat;
params Context
purpose spending
const manager: PaymentKeyHash = "%s";
const deadline: Integer = 1000;
begin
  require Context.Tx.SignedBy(manager);
  require Context.Validity.StartsAtOrAfter(deadline);
  accept
end.|}
    manager_hex

let vesting_datum = data_constr 0 [ data_b "owner"; data_i 1000 ]

let tranches_datum =
  data_constr 0
    [ data_i 1000; data_i 10; data_i 2000; data_i 20; data_b "owner" ]

(* + strict flat composition: signer + lower above the bound accepts. *)
let test_flat_strict_accepts _ =
  let compiled = compile_ok "flat strict" vesting_flat_source in
  accept compiled "signer + lower bound+1"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ "owner" ] ~validity_lower:1001)

(* + strict tick law holds on the flat path: lower == bound rejects. *)
let test_flat_strict_bound_rejects _ =
  let compiled = compile_ok "flat strict" vesting_flat_source in
  reject compiled "signer + lower == bound"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ "owner" ] ~validity_lower:1000)

(* + wrong signer rejects on the flat composition. *)
let test_flat_strict_wrong_key_rejects _ =
  let compiled = compile_ok "flat strict" vesting_flat_source in
  reject compiled "wrong signer + lower bound+1"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ "other" ] ~validity_lower:1001)

(* CU-058 shape: flat datum signer plus a redeemer-field signer. *)
let redeemer_double_sign_source =
  {|program RedeemerDoubleSign;
params Context
purpose spending
type BridgeDatum record
  owner: PaymentKeyHash;
end;
begin
  require Context.Tx.SignedBy(Datum.owner);
  require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
  accept
end.|}

let bridge_datum = data_constr 0 [ data_b "owner" ]

(* + matching redeemer payload with the owner signed accepts. *)
let test_redeemer_double_sign_accepts _ =
  let compiled = compile_ok "redeemer double sign" redeemer_double_sign_source in
  accept compiled "matching redeemer payload, owner signed"
    (flat_ctx ~datum:bridge_datum ~signatories:[ "owner" ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_b "owner" ]))

(* + mismatching payload whose named key did not sign rejects. *)
let test_redeemer_double_sign_mismatch_rejects _ =
  let compiled = compile_ok "redeemer double sign" redeemer_double_sign_source in
  reject compiled "mismatching redeemer payload, owner signed"
    (flat_ctx ~datum:bridge_datum ~signatories:[ "owner" ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_b "other" ]))

(* + malformed redeemers fail closed: short, non-Constr, wrong kind. *)
let test_redeemer_double_sign_malformed_rejects _ =
  let compiled = compile_ok "redeemer double sign" redeemer_double_sign_source in
  reject compiled "short redeemer"
    (flat_ctx ~datum:bridge_datum ~signatories:[ "owner" ] ~validity_lower:0
       ~redeemer:(data_constr 0 []));
  reject compiled "non-Constr redeemer"
    (flat_ctx ~datum:bridge_datum ~signatories:[ "owner" ] ~validity_lower:0
       ~redeemer:(data_i 5));
  reject compiled "wrong-kind redeemer field"
    (flat_ctx ~datum:bridge_datum ~signatories:[ "owner" ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_i 7 ]))

(* + the B1 record boundary also guards the double-sign flat path. *)
let test_redeemer_double_sign_boundary _ =
  let compiled = compile_ok "redeemer double sign" redeemer_double_sign_source in
  reject compiled "two-field datum against one-field record"
    (flat_ctx ~datum:vesting_datum ~signatories:[ "owner" ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_b "owner" ]))

(* + double inclusive validity: both legs must hold. *)
let test_flat_double_inclusive _ =
  let compiled = compile_ok "flat double inclusive" tranches_flat_source in
  accept compiled "both tranches met"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:tranches_datum
       ~signatories:[ "owner" ] ~validity_lower:2000);
  reject compiled "second tranche unmet"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:tranches_datum
       ~signatories:[ "owner" ] ~validity_lower:1500)

(* + declared-const operands lower on the flat composition path. *)
let test_flat_lit_operands _ =
  let manager = String.make 28 'm' in
  let manager_hex =
    String.concat ""
      (List.init 28 (fun _ -> Printf.sprintf "%02x" (Char.code 'm')))
  in
  let compiled = compile_ok "flat lit operands" (lit_flat_source manager_hex) in
  accept compiled "const signer + const deadline met"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ manager ] ~validity_lower:1000);
  reject compiled "const deadline unmet"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ manager ] ~validity_lower:999)

(* CU-053 shape: minting case with manager-signed arms. *)
let mint_signer_source authority_hex manager_hex =
  Printf.sprintf
    {|program BlacklistFlat;
params Context
purpose minting
const manager: PaymentKeyHash = "%s";
type BlacklistAction = (BlacklistInit, BlacklistInsert, BlacklistRemove);
begin
  case Context.Redeemer of
  BlacklistInit: begin
    require Context.Tx.AuthoritySpent("%s", 0);
    require Context.Tx.MintsExactlyOne();
    accept
  end;
  BlacklistInsert: begin
    require Context.Tx.SignedBy(manager);
    require Context.Tx.MintsExactlyOne();
    accept
  end;
  BlacklistRemove: begin
    require Context.Tx.SignedBy(manager);
    accept
  end
  end
end.|}
    manager_hex authority_hex

let authority_hex = String.make 64 '1'
let authority_txid = decode_hex authority_hex
let policy = String.make 28 'p'
let manager_zero = String.make 28 '\000'

let minting_ctx ~entries ~input_refs ~redeemer_tag ~signatories =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries)
    ~input_refs ~signatories
    (Fx.Minting
       { currency_symbol = policy; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })
  |> with_redeemer_and_script_info
       ~redeemer:(data_constr redeemer_tag [])
       ~script_info:
         (data_constr Pv3.ScriptInfo.minting_tag [ data_b policy ])

let good_mint = [ (policy, [ ("t", 1) ]) ]

(* + minting signer arms admit and decide: authority+mint, signer+mint,
   bare signer accept; wrong key rejects. *)
let test_minting_signer_arms _ =
  let manager_hex = String.make 56 '0' in
  let compiled =
    compile_ok "minting signer arms"
      (mint_signer_source authority_hex manager_hex)
  in
  accept compiled "init: authority + exactly-one"
    (minting_ctx ~entries:good_mint
       ~input_refs:[ (authority_txid, 0) ] ~redeemer_tag:0 ~signatories:[]);
  accept compiled "insert: manager + exactly-one"
    (minting_ctx ~entries:good_mint ~input_refs:[ (authority_txid, 0) ]
       ~redeemer_tag:1 ~signatories:[ manager_zero ]);
  reject compiled "insert: wrong key"
    (minting_ctx ~entries:good_mint ~input_refs:[ (authority_txid, 0) ]
       ~redeemer_tag:1 ~signatories:[ "wrong" ]);
  reject compiled "insert: manager absent"
    (minting_ctx ~entries:good_mint ~input_refs:[ (authority_txid, 0) ]
       ~redeemer_tag:1 ~signatories:[]);
  accept compiled "remove: manager alone"
    (minting_ctx ~entries:[] ~input_refs:[] ~redeemer_tag:2
       ~signatories:[ manager_zero ]);
  reject compiled "remove: wrong key"
    (minting_ctx ~entries:[] ~input_refs:[] ~redeemer_tag:2
       ~signatories:[ "wrong" ])

(* + validity under a minting purpose stays refused: the teaching route
   diverts before the canonical E013 purpose gate, so the diagnostic is
   the located E022 (the same refusal HEAD gave CU-053). *)
let validity_minting_source =
  {|program ValidityMinting;
params Context
purpose minting
const deadline: Integer = 1000;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Validity.StartsAtOrAfter(deadline);
    accept
  end;
  Stop: begin
    accept
  end
  end
end.|}

let test_validity_under_minting_refused _ =
  assert_refused ~label:"validity under minting" ~code:"PASC-P5-E022"
    validity_minting_source

(* + validity-only flat bodies stay refused (no signer leg). *)
let validity_only_flat_source =
  {|program ValidityOnly;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  lockUntil: Integer;
end;
begin
  require Context.Validity.StartsAfter(Datum.lockUntil);
  accept
end.|}

let test_validity_only_flat_refused _ =
  assert_refused ~label:"validity-only flat" ~code:"PASC-P5-E022"
    validity_only_flat_source

let suite =
  "n1-sanctioned-compositions"
  >::: [ "flat strict signer+validity accepts" >:: test_flat_strict_accepts;
         "flat strict tick law at bound" >:: test_flat_strict_bound_rejects;
         "flat strict wrong key rejects"
         >:: test_flat_strict_wrong_key_rejects;
         "flat double inclusive validity" >:: test_flat_double_inclusive;
         "flat declared-const operands" >:: test_flat_lit_operands;
         "flat redeemer double-sign accepts" >:: test_redeemer_double_sign_accepts;
         "flat redeemer mismatch rejects"
         >:: test_redeemer_double_sign_mismatch_rejects;
         "flat malformed redeemers reject"
         >:: test_redeemer_double_sign_malformed_rejects;
         "flat double-sign datum boundary" >:: test_redeemer_double_sign_boundary;
         "minting signer arms admit and decide"
         >:: test_minting_signer_arms;
         "validity under minting stays refused"
         >:: test_validity_under_minting_refused;
         "validity-only flat stays refused"
         >:: test_validity_only_flat_refused ]

let () = run_test_tt_main suite
