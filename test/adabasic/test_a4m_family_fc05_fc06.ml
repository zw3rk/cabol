(* FC05+FC06 family ports (post-L4 repair): canonical CONTRACT sources,
   frozen portfolio vectors, and shipped-CLI executable action selection
   including unknown-action rejection.

   The frozen laws are the dossier ones: FC05 claim = beneficiary signed ∧
   validity ≥ deadline ∧ paid ≥ minimum (family operands ben/1000/40);
   FC05 cancel = custodian (cust) signed; FC06 claim = sha256(redeemer)
   opens the hashlock d7ecdf… ∧ buyer signed; FC06 refund = validity ≥
   deadline (1000) ∧ seller signed. Every other action / redeemer rejects. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

let env name =
  match Sys.getenv_opt name with
  | Some value -> value
  | None -> assert_failure (name ^ " is not set")

let cli = env "ADABASIC_A4M_CLI"
let fc05_claim_path = env "ADABASIC_A4M_FC05_CLAIM"
let fc05_cancel_path = env "ADABASIC_A4M_FC05_CANCEL"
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
(* Library half: the compiled artifacts under the portfolio vectors. *)

let sc ~signatories ~validity_lower ~output_addrs =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs fx

(* Substitute ScriptContext field 1 (the redeemer) — the same channel the
   portfolio uses, so these vectors exercise the same walk. *)
let with_redeemer redeemer base =
  match base with
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag,
         List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

(* A Rewarding ScriptInfo in field 2: no family source declares that
   purpose, so every port must refuse it (S-02 gate). *)
let foreign_purpose base =
  match base with
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag,
         List.mapi
           (fun i f ->
             if i = 2 then
               Cabol_uplc.Uplc_ast.Constr
                 (Z.of_int 2,
                  [ Cabol_uplc.Uplc_ast.B (Bytes.of_string "cred") ])
             else f)
           fields)
  | other -> other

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
  let a = arts_of "FC05 cancel" fc05_cancel_path in
  accepts "cancel/cust" a
    (sc ~signatories:[ "cust" ] ~validity_lower:2000 ~output_addrs:[ ("x", 1) ]);
  rejects "cancel/ben" a
    (sc ~signatories:[ "ben" ] ~validity_lower:2000 ~output_addrs:[ ("x", 1) ]);
  rejects "cancel/empty" a
    (sc ~signatories:[] ~validity_lower:0 ~output_addrs:[]);
  rejects "cancel/rewarding" a
    (foreign_purpose
       (sc ~signatories:[ "cust" ] ~validity_lower:2000
          ~output_addrs:[ ("x", 1) ]))

let test_fc05_claim _ =
  let a = arts_of "FC05 claim" fc05_claim_path in
  accepts "claim/ben-late-paid" a
    (sc ~signatories:[ "ben" ] ~validity_lower:2000
       ~output_addrs:[ ("ben", 50) ]);
  rejects "claim/underpaid" a
    (sc ~signatories:[ "ben" ] ~validity_lower:2000
       ~output_addrs:[ ("ben", 5) ]);
  rejects "claim/early" a
    (sc ~signatories:[ "ben" ] ~validity_lower:0 ~output_addrs:[ ("ben", 50) ]);
  rejects "claim/unsigned" a
    (sc ~signatories:[ "cust" ] ~validity_lower:2000
       ~output_addrs:[ ("ben", 50) ]);
  rejects "claim/rewarding" a
    (foreign_purpose
       (sc ~signatories:[ "ben" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 50) ]))

let test_fc06_claim _ =
  let a = arts_of "FC06 claim" fc06_port_path in
  let preimage = Bytes.of_string "open-sesame" in
  let digest =
    let hex = Cabol_common.Sha256.hex_bytes preimage in
    Bytes.init (String.length hex / 2) (fun i ->
        Char.chr
          (int_of_string
             ("0x" ^ String.sub hex (i * 2) 2)))
  in
  let ctx ~redeemer ~signatories =
    with_redeemer (Cabol_uplc.Uplc_ast.B redeemer)
      (sc ~signatories ~validity_lower:2000 ~output_addrs:[ ("ben", 50) ])
  in
  accepts "claim/preimage+buyer" a
    (ctx ~redeemer:preimage ~signatories:[ "buyer" ]);
  rejects "claim/buyer-absent" a
    (ctx ~redeemer:preimage ~signatories:[ "other" ]);
  rejects "claim/wrong-preimage" a
    (ctx ~redeemer:(Bytes.of_string "guess") ~signatories:[ "buyer" ]);
  rejects "claim/empty-preimage" a
    (ctx ~redeemer:Bytes.empty ~signatories:[ "buyer" ]);
  (* Comparing rather than hashing would accept this. *)
  rejects "claim/digest-as-preimage" a
    (ctx ~redeemer:digest ~signatories:[ "buyer" ]);
  rejects "claim/rewarding" a
    (foreign_purpose (ctx ~redeemer:preimage ~signatories:[ "buyer" ]))
let test_fc06_refund _ =
  let a = arts_of "FC06 refund" fc06_refund_path in
  accepts "refund/seller-late" a
    (sc ~signatories:[ "seller" ] ~validity_lower:2000 ~output_addrs:[]);
  rejects "refund/seller-early" a
    (sc ~signatories:[ "seller" ] ~validity_lower:999 ~output_addrs:[]);
  rejects "refund/wrong-signer" a
    (sc ~signatories:[ "buyer" ] ~validity_lower:2000 ~output_addrs:[]);
  rejects "refund/rewarding" a
    (foreign_purpose
       (sc ~signatories:[ "seller" ] ~validity_lower:2000 ~output_addrs:[]))

(* ------------------------------------------------------------------ *)
(* CLI half: the shipped binary drives the ports, and the contract
   namespace's validator selection is the executable action dispatch —
   an unknown action is refused before anything compiles. *)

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

let test_cli_family_ports _ =
  let cases =
    [ ("check claim", [ "check"; fc05_claim_path ], 0);
      ("check cancel", [ "check"; fc05_cancel_path ], 0);
      ("check port", [ "check"; fc06_port_path ], 0);
      ("check refund", [ "check"; fc06_refund_path ], 0);
      ("compile port", [ "compile"; fc06_port_path; "-o"; "/tmp/a4m-fc06.uplc" ], 0);
      ("compile refund",
       [ "compile"; fc06_refund_path; "-o"; "/tmp/a4m-fc06r.uplc" ], 0);
      ("eval cancel cust", [ "eval"; fc05_cancel_path; "--tx-signer"; "cust" ], 0);
      ("eval cancel ben", [ "eval"; fc05_cancel_path; "--tx-signer"; "ben" ], 2);
      ("eval refund seller late",
       [ "eval"; fc06_refund_path; "--tx-signer"; "seller";
         "--tx-validity-lower"; "2000" ], 0);
      ("eval refund seller early",
       [ "eval"; fc06_refund_path; "--tx-signer"; "seller";
         "--tx-validity-lower"; "999" ], 2);
      ("eval refund wrong signer",
       [ "eval"; fc06_refund_path; "--tx-signer"; "buyer";
         "--tx-validity-lower"; "2000" ], 2);
      (* The claim port is fail-closed under the teaching redeemer: without
         the preimage the hashlock stays shut (the CLI eval context cannot
         carry one), which is the honest verdict, not a theater accept. *)
      ("eval port buyer", [ "eval"; fc06_port_path; "--tx-signer"; "buyer" ], 2) ]
  in
  List.iter
    (fun (label, args, expected) ->
      let status, out, err = Cli.run args in
      assert_bool
        (Printf.sprintf "%s: status=%d out=%S err=%S" label status out err)
        (status = expected))
    cases

let test_cli_unknown_action_rejected _ =
  (* Unknown action on the FC05 claim port: the contract namespace refuses
     the validator (action) before reading the source. *)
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
  (* A well-formed but absent action for THIS contract: FamilyHashlock has
     no Cancel validator, so the checked envelope refuses it. *)
  let status, _, err =
    Cli.run
      [ "contract"; "eval"; fc06_port_path; "--validator"; "Cancel";
        "--custodian-hex"; String.make 56 'f' ]
  in
  assert_bool
    (Printf.sprintf "absent action: status=%d err=%S" status err)
    (status = 1)

let suite =
  "a4m-family-fc05-fc06" >::: [
    "fc05_cancel_cell" >:: test_fc05_cancel;
    "fc05_claim_cell" >:: test_fc05_claim;
    "fc06_claim_cell" >:: test_fc06_claim;
    "fc06_refund_cell" >:: test_fc06_refund;
    "cli_family_ports" >:: test_cli_family_ports;
    "cli_unknown_action_rejected" >:: test_cli_unknown_action_rejected;
  ]

let () = run_test_tt_main suite
