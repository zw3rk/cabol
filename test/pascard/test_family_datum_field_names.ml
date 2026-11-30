(* T1 — family FC05/FC06 Datum field spellings bind Constr indices.

   Frozen FC05 ABI: Constr 0 [beneficiary, custodian, deadline, minimum]
   → indices 0, 1, 2, 3. Claim SignedBy(Datum.custodian) must read index 1,
   not the role-hardcoded beneficiary index 0. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let project_root =
  let rec search dir =
    let dune_project = Filename.concat dir "dune-project" in
    let git = Filename.concat dir ".git" in
    if Sys.file_exists dune_project && Sys.file_exists git then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then
        failwith
          "pascard test: could not find source root (dune-project + .git)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let fc05_cell =
  Filename.concat project_root
    "examples/family/contracts/FC05-vault-claim-cancel/pascard"

let fc06_cell =
  Filename.concat project_root
    "examples/family/contracts/FC06-htlc-hashlock/pascard"

let read_file path = In_channel.with_open_text path In_channel.input_all

let compile_ok label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))

(* Lane 88 r22: [src] is not the locked surface, so the product route
   retires it with the single located retirement diagnostic and no
   artifact. *)
let retire_code = "PASC-SURFACE-RETIRED"

let retire_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let assert_product_retires ~label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(label ^ ": retired source produces no artifact") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error diagnostic")
    ~printer:string_of_int 1 (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) retire_code
    d.Cabol_backend.Diagnostic.code;
  assert_equal ~msg:(label ^ ": the retirement message")
    ~printer:(fun s -> s) retire_message
    d.Cabol_backend.Diagnostic.message;
  match d.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retire diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") ~printer:string_of_int 1
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": primary col start")
        ~printer:string_of_int 1 loc.Cabol_backend.Diagnostic.col_start;
      assert_equal ~msg:(label ^ ": primary col end") ~printer:string_of_int
        2 loc.Cabol_backend.Diagnostic.col_end

module Pv3 = Cabol_common.Plutus_v3

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

(* FAM-2/LD-P3: the enrolled vault is locked surface, so its PaymentKeyHash
   datum fields and signatories must be ledger-shaped 28-byte keys; the
   short teaching labels the older route tolerated reject as malformed.
   The frozen Constr 0 [beneficiary, custodian, deadline, minimum] ABI the
   test pins is unchanged — only the key bytes are ledger-shaped. *)
let ben28 = String.make 28 'b'
let cust28 = String.make 28 'c'
let other28 = String.make 28 'o'

let vault_datum ?(ben = ben28) ?(cust = cust28) ?(deadline = 1000)
    ?(minimum = 40) () =
  data_constr 0
    [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust);
      data_i deadline; data_i minimum ]

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let spending_data ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "fc05-datum-fields"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "ben" })

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let with_outputs_data outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = Pv3.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | data -> data

let vault_ctx ~redeemer ~datum ~signatories ~validity_lower ~outputs =
  let output_data =
    List.map
      (fun (pkh, lovelace) ->
        Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ())
      outputs
  in
  spending_data ~signatories ~validity_lower ~outputs
  |> with_outputs_data output_data
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let claim_redeemer = data_constr 0 []
let cancel_redeemer = data_constr 1 []

let claim ?(datum = vault_datum ()) outputs signers lower =
  vault_ctx ~redeemer:claim_redeemer ~datum
    ~signatories:signers ~validity_lower:lower ~outputs

let cancel ?(datum = vault_datum ()) outputs signers lower =
  vault_ctx ~redeemer:cancel_redeemer ~datum
    ~signatories:signers ~validity_lower:lower ~outputs

(* Lane 88 r22: tests 0-1 feed the inline older-route source, which
   retires at the product route (the frozen 0/1/2/3 ABI is pinned by the
   locked vault eval in test 2). *)

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let fc05_dispatch ~claim_signer ~paid_beneficiary =
  Printf.sprintf
    {|program VaultClaimCancelV2;
params Context
type VaultDatum record
  beneficiary: PaymentKeyHash;
  custodian: PaymentKeyHash;
  deadline: Integer;
  minimum: Integer;
end;
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.%s);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.%s, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.
|}
    claim_signer paid_beneficiary

(* Lane 88 r22: the inline older-route dispatch source is not the
   locked surface, so the product route retires it with the single
   retirement diagnostic and no artifact. The frozen 0/1/2/3 ABI itself
   is pinned by the locked vault eval below. *)
let test_inline_dispatch_retires_at_product_route _ =
  let src = fc05_dispatch ~claim_signer:"custodian" ~paid_beneficiary:"beneficiary" in
  assert_product_retires ~label:"inline custodian-claim dispatch retires" src

let test_unknown_fc05_datum_field_retires _ =
  let src = fc05_dispatch ~claim_signer:"owner" ~paid_beneficiary:"beneficiary" in
  (* Lane 88 r22: the undeclared [owner] field no longer reaches the
     precise E023 refusal — every non-locked source retires up front
     with the single retirement diagnostic. *)
  assert_product_retires ~label:"unknown Datum.owner retires" src

let test_vault_pascard_still_binds_frozen_abi _ =
  let src = read_file (Filename.concat fc05_cell "vault.pascard") in
  let compiled = compile_ok "vault.pascard" src in
  assert_equal ~msg:"vault residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "vault claim beneficiary signer"
    (claim [ (ben28, 40) ] [ ben28 ] 1000);
  reject compiled "vault claim custodian is not the Claim signer"
    (claim [ (ben28, 40) ] [ cust28 ] 1000);
  accept compiled "vault cancel custodian signer"
    (cancel [ (other28, 0) ] [ cust28 ] 0);
  reject compiled "vault cancel beneficiary is not the Cancel signer"
    (cancel [ (other28, 0) ] [ ben28 ] 0)

let test_fc06_port_still_compiles _ =
  let src = read_file (Filename.concat fc06_cell "port.pascard") in
  let compiled = compile_ok "FC06 port.pascard" src in
  assert_equal ~msg:"FC06 residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "FC06 produced UPLC" (String.length compiled.Arts.uplc_text > 0)

let suite =
  "family-datum-field-names" >:::
  [ "inline older-route dispatch source retires at the product route"
    >:: test_inline_dispatch_retires_at_product_route;
    "unknown FC05 Datum field inline source retires at the product route"
    >:: test_unknown_fc05_datum_field_retires;
    "vault.pascard still binds frozen 0/1/2/3 ABI"
    >:: test_vault_pascard_still_binds_frozen_abi;
    "FC06 port still compiles" >:: test_fc06_port_still_compiles ]

let () = run_test_tt_main suite
