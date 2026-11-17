(* FC05+FC06 family ports (post-L4 repair): support stems stay PARAMETER-
   shaped; combined public ports dispatch Claim/Cancel/Claim/Refund from the
   redeemer Constr inside one residual artifact.

   Frozen law: FC05 claim = beneficiary signed ∧ validity ≥ deadline ∧ paid ≥
   minimum (family operands ben/1000/40); FC05 cancel = custodian signed;
   FC06 claim = sha256(preimage) opens the hashlock ∧ buyer signed; FC06
   refund = validity lower strictly after deadline (lower > 1000) ∧ seller
   signed. Unknown Constr tags / wrong arity / foreign purpose reject. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let env name =
  match Sys.getenv_opt name with
  | Some value -> value
  | None -> assert_failure (name ^ " is not set")

let cli = env "ADABASIC_A4M_CLI"
let fc05_claim_path = env "ADABASIC_A4M_FC05_CLAIM"
let fc05_cancel_path = env "ADABASIC_A4M_FC05_CANCEL"
let fc05_port_path = env "ADABASIC_A4M_FC05_PORT"
let fc06_port_path = env "ADABASIC_A4M_FC06_PORT"
let fc06_refund_path = env "ADABASIC_A4M_FC06_REFUND"

let read_file path = In_channel.with_open_text path In_channel.input_all

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

(* ------------------------------------------------------------------ *)
(* Stem half: PARAMETER teaching ports (support only, not qualification). *)

let sc ~signatories ~validity_lower ~output_addrs =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs fx

let foreign_purpose base =
  match base with
  | U.Constr (tag, fields) ->
      U.Constr
        (tag,
         List.mapi
           (fun i f ->
             if i = 2 then
               U.Constr (Z.of_int 2, [ U.B (Bytes.of_string "cred") ])
             else f)
           fields)
  | other -> other

(* ------------------------------------------------------------------ *)
(* Combined-port half: canonical V3 Spending ScriptInfo carries Just datum;
   Claim/Cancel/Refund are Constr redeemers (same shape as
   test_contract_context_fc0506). *)

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

(* Family portfolio credentials: sha256("c32.credential:" ^ name)[:28]. *)
let family_cred name =
  let digest =
    Digestif.SHA256.to_raw_string
      (Digestif.SHA256.digest_string ("c32.credential:" ^ name))
  in
  String.sub digest 0 28

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let output ~pkh ~lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ()

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let script_context ~redeemer ~datum ~outputs ~signatories ~lower =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower:lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "a4m-combined-tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let arts_of label path =
  let out = Surface.parse_and_compile (read_file path) in
  match out.Compile.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "%s: no artifacts: %s" label
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some a ->
      assert_bool (label ^ ": residual mode")
        (a.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
      a

module F05 = Cabol_adabasic.Basic_fc05_residual
module F06 = Cabol_adabasic.Basic_fc06_residual

let key name =
  let bytes = Bytes.make 28 '\000' in
  Bytes.blit_string name 0 bytes 0 (min (String.length name) 28);
  bytes

let hex_of_bytes bytes =
  let buf = Buffer.create (Bytes.length bytes * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let outcome_arts label = function
  | Ok compiled ->
      let out = F05.compile_outcome compiled in
      (match out.Compile.artifacts with
       | Some a ->
           assert_bool (label ^ ": residual mode")
             (a.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
           a
       | None ->
           assert_failure
             (Printf.sprintf "%s: residual compile produced no artifacts: %s" label
                (String.concat "; "
                   (List.map Diagnostic.to_string out.diagnostics))))
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: residual compile failed: %s" label
           (F05.error_to_string err))

let arts_of_claim_stem path =
  outcome_arts "FC05 claim stem"
    (F05.compile_claim_source ~filename:path ~source:(read_file path)
       ~beneficiary:(key "ben") ~deadline:(Z.of_int 1000) ~minimum:(Z.of_int 40))

let arts_of_cancel_stem path =
  outcome_arts "FC05 cancel stem"
    (F05.compile_cancel_source ~filename:path ~source:(read_file path)
       ~custodian:(key "cust"))

let arts_of_refund_stem path =
  match
    F06.compile_refund_source ~filename:path ~source:(read_file path)
      ~seller:(key "seller") ~deadline:(Z.of_int 1000)
  with
  | Ok compiled ->
      let out = F06.compile_outcome compiled in
      (match out.Compile.artifacts with
       | Some a ->
           assert_bool "FC06 refund stem: residual mode"
             (a.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
           a
       | None ->
           assert_failure
             (Printf.sprintf "FC06 refund stem: no artifacts: %s"
                (String.concat "; "
                   (List.map Diagnostic.to_string out.diagnostics))))
  | Error err ->
      assert_failure
        (Printf.sprintf "FC06 refund stem: %s" (F06.error_to_string err))


let accepts label arts ctx =
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval_reference.string_of_outcome
          (Eval_reference.evaluate_validator_with_data arts ctx)))
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts ctx))

let rejects label arts ctx =
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval_reference.string_of_outcome
          (Eval_reference.evaluate_validator_with_data arts ctx)))
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts ctx))

let test_fc05_cancel _ =
  let a = arts_of_cancel_stem fc05_cancel_path in
  let cust = Bytes.to_string (key "cust") in
  let ben = Bytes.to_string (key "ben") in
  accepts "cancel/cust" a
    (sc ~signatories:[ cust ] ~validity_lower:2000 ~output_addrs:[ ("x", 1) ]);
  rejects "cancel/ben" a
    (sc ~signatories:[ ben ] ~validity_lower:2000 ~output_addrs:[ ("x", 1) ]);
  rejects "cancel/empty" a
    (sc ~signatories:[] ~validity_lower:0 ~output_addrs:[]);
  rejects "cancel/rewarding" a
    (foreign_purpose
       (sc ~signatories:[ cust ] ~validity_lower:2000
          ~output_addrs:[ ("x", 1) ]))

let test_fc05_claim _ =
  let a = arts_of_claim_stem fc05_claim_path in
  let ben = Bytes.to_string (key "ben") in
  let cust = Bytes.to_string (key "cust") in
  accepts "claim/ben-late-paid" a
    (sc ~signatories:[ ben ] ~validity_lower:2000
       ~output_addrs:[ (ben, 50) ]);
  rejects "claim/underpaid" a
    (sc ~signatories:[ ben ] ~validity_lower:2000
       ~output_addrs:[ (ben, 5) ]);
  (* Lane 89 r3 (R2-B4): the payee leg compares the exact payment
     credential — an output paid to anyone else rejects. *)
  rejects "claim/wrong-payee" a
    (sc ~signatories:[ ben ] ~validity_lower:2000
       ~output_addrs:[ (cust, 50) ]);
  rejects "claim/early" a
    (sc ~signatories:[ ben ] ~validity_lower:0 ~output_addrs:[ (ben, 50) ]);
  rejects "claim/unsigned" a
    (sc ~signatories:[ cust ] ~validity_lower:2000
       ~output_addrs:[ (ben, 50) ]);
  rejects "claim/rewarding" a
    (foreign_purpose
       (sc ~signatories:[ ben ] ~validity_lower:2000
          ~output_addrs:[ (ben, 50) ]))

let test_fc05_combined _ =
  let a = arts_of "FC05 combined port" fc05_port_path in
  let ben = family_cred "ben" in
  let cust = family_cred "cust" in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust); data_i 1000;
        data_i 40 ]
  in
  let claim = data_constr 0 [] in
  let cancel = data_constr 1 [] in
  let unknown = data_constr 9 [] in
  accepts "combined/claim" a
    (script_context ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:40 ]
       ~signatories:[ ben ] ~lower:1000);
  rejects "combined/claim-underpaid" a
    (script_context ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:39 ]
       ~signatories:[ ben ] ~lower:1000);
  rejects "combined/claim-early" a
    (script_context ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:40 ]
       ~signatories:[ ben ] ~lower:999);
  rejects "combined/claim-wrong-signer" a
    (script_context ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:40 ]
       ~signatories:[ cust ] ~lower:1000);
  accepts "combined/cancel" a
    (script_context ~redeemer:cancel ~datum ~outputs:[]
       ~signatories:[ cust ] ~lower:0);
  rejects "combined/cancel-wrong-signer" a
    (script_context ~redeemer:cancel ~datum ~outputs:[]
       ~signatories:[ ben ] ~lower:0);
  rejects "combined/unknown-action" a
    (script_context ~redeemer:unknown ~datum ~outputs:[]
       ~signatories:[ cust ] ~lower:0);
  rejects "combined/rewarding" a
    (foreign_purpose
       (script_context ~redeemer:cancel ~datum ~outputs:[]
          ~signatories:[ cust ] ~lower:0))

let test_fc06_claim _ =
  let a = arts_of "FC06 combined port" fc06_port_path in
  let seller = family_cred "seller" in
  let buyer = family_cred "buyer" in
  let preimage = Bytes.of_string "c32-r6-preimage" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let digest_as_preimage = hashlock in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string seller); U.B (Bytes.of_string buyer);
        U.B hashlock; data_i 1000 ]
  in
  let claim_of bytes = data_constr 0 [ U.B bytes ] in
  let refund = data_constr 1 [] in
  accepts "claim/preimage+buyer" a
    (script_context ~redeemer:(claim_of preimage) ~datum ~outputs:[]
       ~signatories:[ buyer ] ~lower:0);
  rejects "claim/buyer-absent" a
    (script_context ~redeemer:(claim_of preimage) ~datum ~outputs:[]
       ~signatories:[ family_cred "other" ] ~lower:0);
  rejects "claim/wrong-preimage" a
    (script_context ~redeemer:(claim_of (Bytes.of_string "guess")) ~datum
       ~outputs:[] ~signatories:[ buyer ] ~lower:0);
  rejects "claim/empty-preimage" a
    (script_context ~redeemer:(claim_of Bytes.empty) ~datum ~outputs:[]
       ~signatories:[ buyer ] ~lower:0);
  (* Comparing rather than hashing would accept this. *)
  rejects "claim/digest-as-preimage" a
    (script_context ~redeemer:(claim_of digest_as_preimage) ~datum ~outputs:[]
       ~signatories:[ buyer ] ~lower:0);
  rejects "claim/bare-bytes-redeemer" a
    (script_context ~redeemer:(U.B preimage) ~datum ~outputs:[]
       ~signatories:[ buyer ] ~lower:0);
  rejects "claim/rewarding" a
    (foreign_purpose
       (script_context ~redeemer:(claim_of preimage) ~datum ~outputs:[]
          ~signatories:[ buyer ] ~lower:0));
  (* Combined-port refund cells (strict lower > deadline). *)
  accepts "combined/refund-after" a
    (script_context ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:1001);
  rejects "combined/refund-equal" a
    (script_context ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:1000);
  rejects "combined/refund-early" a
    (script_context ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:999);
  rejects "combined/refund-wrong-signer" a
    (script_context ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ buyer ] ~lower:1001)

let test_fc06_refund _ =
  (* Support stem only — PARAMETER refund.abas, not the qualifying artifact. *)
  let a = arts_of_refund_stem fc06_refund_path in
  let seller = Bytes.to_string (key "seller") in
  let buyer = Bytes.to_string (key "buyer") in
  accepts "refund/seller-late" a
    (sc ~signatories:[ seller ] ~validity_lower:2000 ~output_addrs:[]);
  rejects "refund/seller-early" a
    (sc ~signatories:[ seller ] ~validity_lower:999 ~output_addrs:[]);
  rejects "refund/wrong-signer" a
    (sc ~signatories:[ buyer ] ~validity_lower:2000 ~output_addrs:[]);
  rejects "refund/rewarding" a
    (foreign_purpose
       (sc ~signatories:[ seller ] ~validity_lower:2000 ~output_addrs:[]))

(* ------------------------------------------------------------------ *)
(* CLI half: stems keep teaching eval; combined ports check/compile and
   refuse unknown CLI validators. Combined eval without Constr+datum is
   fail-closed (honest), not a theater accept. *)

module Cli = struct
  let run args =
    let out = Filename.temp_file "adabasic-a4m-" ".stdout" in
    let err = Filename.temp_file "adabasic-a4m-" ".stderr" in
    let command =
      String.concat " " (List.map Filename.quote (cli :: args))
      ^ " >" ^ Filename.quote out ^ " 2>" ^ Filename.quote err
    in
    let status = Sys.command command in
    let result = (status, read_file out, read_file err) in
    Sys.remove out;
    Sys.remove err;
    result
end

(* Lane 96 r3 (Fable review r1 B1): the parameterized Claim/Cancel support
   stems compile on the public route through their structural plans, so the
   bare check/compile pins stay at the BASE accept exit (exit 0), as do the
   combined ports and the non-catalog Refund stem. *)
let test_cli_family_ports _ =
  let cust_hex = hex_of_bytes (key "cust") in
  let ben_hex = hex_of_bytes (key "ben") in
  let cases =
    [ ("check claim stem", [ "check"; fc05_claim_path ], 0);
      ("check cancel stem", [ "check"; fc05_cancel_path ], 0);
      ("check fc05 port", [ "check"; fc05_port_path ], 0);
      ("check fc06 port", [ "check"; fc06_port_path ], 0);
      ("check refund stem", [ "check"; fc06_refund_path ], 0);
      ("compile fc05 port",
       [ "compile"; fc05_port_path; "-o"; "/tmp/a4m-fc05.uplc" ], 0);
      ("compile fc06 port",
       [ "compile"; fc06_port_path; "-o"; "/tmp/a4m-fc06.uplc" ], 0);
      ("compile claim support",
       [ "compile"; fc05_claim_path; "-o"; "/tmp/a4m-fc05c.uplc" ], 0);
      ("compile cancel support",
       [ "compile"; fc05_cancel_path; "-o"; "/tmp/a4m-fc05x.uplc" ], 0);
      ("compile refund support",
       [ "compile"; fc06_refund_path; "-o"; "/tmp/a4m-fc06r.uplc" ], 0);
      (* Generic eval has no parameter flags.  It must fail closed rather than
         invent values for the source-declared Seller and Deadline. *)
      ("eval refund support is unapplied",
       [ "eval"; fc06_refund_path; "--tx-signer"; "seller";
         "--tx-validity-lower"; "2000" ], 3);
      ("contract eval cancel cust",
       [ "contract"; "eval"; fc05_cancel_path; "--validator"; "Cancel";
         "--custodian-hex"; cust_hex; "--tx-signer-hex"; cust_hex ], 0);
      ("contract eval cancel ben",
       [ "contract"; "eval"; fc05_cancel_path; "--validator"; "Cancel";
         "--custodian-hex"; cust_hex; "--tx-signer-hex"; ben_hex ], 2);
      (* Combined FC06 under teaching redeemer/datum cannot open the
         hashlock — fail-closed, not a theater accept. *)
      ("eval fc06 port buyer",
       [ "eval"; fc06_port_path; "--tx-signer"; "buyer" ], 2);
      ("eval fc05 port cust",
       [ "eval"; fc05_port_path; "--tx-signer"; "cust" ], 2) ]
  in
  List.iter
    (fun (label, args, expected) ->
      let status, out, err = Cli.run args in
      assert_bool
        (Printf.sprintf "%s: status=%d out=%S err=%S" label status out err)
        (status = expected);
      ignore err)
    cases

let test_cli_unknown_action_rejected _ =
  (* Unknown validator name on a stem: refused before source execution. *)
  let status, _, err =
    Cli.run
      [ "contract"; "eval"; fc05_claim_path; "--validator"; "Steal";
        "--custodian-hex"; String.make 56 'f' ]
  in
  assert_bool
    (Printf.sprintf "unknown validator: status=%d err=%S" status err)
    (status = 1);
  assert_bool "unknown validator diagnostic"
    (includes err "ABAS-CLI-CONTRACT-VALIDATOR");
  (* Combined FC05 names its validator Vault — Claim is not a CLI action. *)
  let status, _, err =
    Cli.run
      [ "contract"; "eval"; fc05_port_path; "--validator"; "Claim";
        "--custodian-hex"; String.make 56 'f' ]
  in
  assert_bool
    (Printf.sprintf "combined absent Claim selector: status=%d err=%S" status
       err)
    (status = 1);
  (* Combined FC06 names Htlc — Cancel is absent. *)
  let status, _, err =
    Cli.run
      [ "contract"; "eval"; fc06_port_path; "--validator"; "Cancel";
        "--custodian-hex"; String.make 56 'f' ]
  in
  assert_bool
    (Printf.sprintf "absent Cancel on Htlc: status=%d err=%S" status err)
    (status = 1)

let suite =
  "a4m-family-fc05-fc06" >::: [
    "fc05_cancel_cell" >:: test_fc05_cancel;
    "fc05_claim_cell" >:: test_fc05_claim;
    "fc05_combined_cell" >:: test_fc05_combined;
    "fc06_claim_cell" >:: test_fc06_claim;
    "fc06_refund_cell" >:: test_fc06_refund;
    "cli_family_ports" >:: test_cli_family_ports;
    "cli_unknown_action_rejected" >:: test_cli_unknown_action_rejected;
  ]

let () = run_test_tt_main suite
