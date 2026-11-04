(* GEN-3 — user aliases (integer consts) and N-arm Constr dispatch.

   Three SignedBy+accept arms dispatch on the user's constructor tags 0/1/2.
   Integer (and PosixTime/Lovelace) consts may stand where a literal already
   may in a validity or paid-minimum operand. PKH consts stay. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic

(* FAM-2 (user decision 2026-11-03): ben/cust/wait are the frozen
   ben/cust credentials plus one synthetic frozen key; vectors carry
   the decoded 28-byte keys. *)
let decode_gen_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

(* The dispatch trio uses synthetic keys (distinct from the frozen Owner
   credential the floor tests pin). *)
let dispatch_ben_hex = "b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1"
let dispatch_cust_hex = "c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1"
let dispatch_wait_hex = "f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1f1"

let owner_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let owner_bytes =
  let n = String.length owner_hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub owner_hex (2 * i) 2)))

let owner_pkh = Bytes.to_string owner_bytes

let pkh_ben = decode_gen_hex dispatch_ben_hex
let pkh_cust = decode_gen_hex dispatch_cust_hex
let pkh_wait = decode_gen_hex dispatch_wait_hex

let consts_block =
  "const ben: PaymentKeyHash = \""
  ^ dispatch_ben_hex
  ^ "\";\nconst cust: PaymentKeyHash = \""
  ^ dispatch_cust_hex
  ^ "\";\nconst wait: PaymentKeyHash = \""
  ^ dispatch_wait_hex
  ^ "\";\n"

let go_stop_wait_source =
  {|program GoStopWait;
params Context
type Action = (Go, Stop, Wait);
|}
  ^ consts_block
  ^ {|begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(ben);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(cust);
    accept
  end;
  Wait: begin
    require Context.Tx.SignedBy(wait);
    accept
  end
  end
end.|}

let unsupported_third_arm_source =
  {|program GoStopWaitUnsupported;
params Context
type Action = (Go, Stop, Wait);
|}
  ^ consts_block
  ^ {|begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(ben);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(cust);
    accept
  end;
  Wait: begin
    require Context.Tx.SignedBy(wait);
    require Context.Tx.MintsExactlyOne();
    accept
  end
  end
end.|}

let default_arm_source =
  {|program GoStopWaitDefault;
params Context
type Action = (Go, Stop, Wait);
|}
  ^ consts_block
  ^ {|begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(ben);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(cust);
    accept
  end;
  Wait: begin
    require Context.Tx.SignedBy(wait);
    accept
  end;
  else: begin
    accept
  end
  end
end.|}

let floor_const_source =
  Printf.sprintf
    {|program FloorAlias;
params Context
const Floor: Integer = 1000;
const Owner: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(Owner);
  require Context.Validity.StartsAtOrAfter(Floor);
  accept
end.|}
    owner_hex

let vault_record_source =
  {|program VaultRecord;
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
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.|}

let unknown_const_source =
  Printf.sprintf
    {|program UnknownFloor;
params Context
const Owner: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(Owner);
  require Context.Validity.StartsAtOrAfter(MissingFloor);
  accept
end.|}
    owner_hex

let integer_const_as_signer_source =
  {|program FloorAsSigner;
params Context
const Floor: Integer = 1000;
begin
  require Context.Tx.SignedBy(Floor);
  accept
end.|}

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

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let rec loop i =
    if i + String.length n > String.length h then false
    else if String.sub h i (String.length n) = n then true
    else loop (i + 1)
  in
  String.length n = 0 || loop 0

let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let spending_data ?(signatories = []) ?(validity_lower = 0)
    ?(outputs = [ (pkh_ben, 40) ]) () =
  Fx.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
    (Fx.Spending
       { tx_id = "gen3-aliases-control"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = pkh_ben })

let with_redeemer redeemer = function
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let go_redeemer = data_constr 0 []
let stop_redeemer = data_constr 1 []
let wait_redeemer = data_constr 2 []

let ctx ~redeemer ~signatories =
  spending_data ~signatories () |> with_redeemer redeemer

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

let error_diagnostics out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let assert_fail_closed ~label ~must_codes src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  assert_bool
    (label ^ " must error: " ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (errors <> []);
  let text = diagnostics_text errors in
  assert_bool
    (label ^ " must not emit a vault residual: " ^ text)
    (not
       (contains_ci text "unknown vault action"
       || contains_ci text "unknown recovery action"
       || contains_ci text "family-fc05"));
  assert_bool
    (label ^ " must mention " ^ String.concat " or " must_codes ^ ": " ^ text)
    (List.exists
       (fun code ->
         List.exists
           (fun (d : Diag.t) -> String.equal d.Diag.code code)
           errors)
       must_codes)

(* − Go/Stop/Wait three SignedBy+accept arms compile; matching Constr tag
   and signer accept; other tags/signers reject. *)
let test_go_stop_wait_compiles_and_dispatches_on_tags _ =
  let compiled = compile_ok "Go/Stop/Wait SignedBy+accept" go_stop_wait_source in
  assert_equal ~msg:"Go/Stop/Wait residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "Go/Stop/Wait produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  accept compiled "Go + ben"
    (ctx ~redeemer:go_redeemer ~signatories:[ pkh_ben ]);
  reject compiled "Go + cust"
    (ctx ~redeemer:go_redeemer ~signatories:[ pkh_cust ]);
  reject compiled "Go + wait"
    (ctx ~redeemer:go_redeemer ~signatories:[ pkh_wait ]);
  accept compiled "Stop + cust"
    (ctx ~redeemer:stop_redeemer ~signatories:[ pkh_cust ]);
  reject compiled "Stop + ben"
    (ctx ~redeemer:stop_redeemer ~signatories:[ pkh_ben ]);
  accept compiled "Wait + wait"
    (ctx ~redeemer:wait_redeemer ~signatories:[ pkh_wait ]);
  reject compiled "Wait + ben"
    (ctx ~redeemer:wait_redeemer ~signatories:[ pkh_ben ]);
  reject compiled "unknown Constr 3"
    (ctx ~redeemer:(data_constr 3 []) ~signatories:[ pkh_ben ]);
  reject compiled "int redeemer is not a constructor"
    (ctx ~redeemer:(U.I Z.zero) ~signatories:[ pkh_ben ])

(* + Integer const Floor as StartsAtOrAfter operand + PKH const signer. *)
let test_integer_const_validity_floor _ =
  let compiled = compile_ok "Floor Integer const + Owner PKH" floor_const_source in
  assert_equal ~msg:"Floor residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories ~validity_lower =
    spending_data ~signatories ~validity_lower ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner + validity_lower = 1000"
    (data ~signatories:[ owner_pkh ] ~validity_lower:1000);
  accept compiled "Owner + validity_lower = 1001"
    (data ~signatories:[ owner_pkh ] ~validity_lower:1001);
  reject compiled "Owner + validity_lower = 999"
    (data ~signatories:[ owner_pkh ] ~validity_lower:999);
  reject compiled "wrong signer at time 1000"
    (data ~signatories:[ pkh_ben ] ~validity_lower:1000);
  reject compiled "missing signer at time 1000"
    (data ~signatories:[] ~validity_lower:1000)

(* + two-arm vault with declared record (GEN-2 syntax) still compiles. *)
let test_two_arm_vault_record_still_compiles _ =
  let compiled = compile_ok "two-arm vault record" vault_record_source in
  assert_equal ~msg:"vault-record residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "vault-record produced UPLC"
    (String.length compiled.Arts.uplc_text > 0)

(* − unknown const name as an integer operand fail-closes. *)
let test_unknown_const_name_fail_closes _ =
  assert_fail_closed ~label:"unknown const name MissingFloor"
    ~must_codes:[ "PASC-P5-E005" ] unknown_const_source

(* − integer const used as SignedBy operand fail-closes. *)
let test_integer_const_used_as_signer_fail_closes _ =
  assert_fail_closed ~label:"Integer const Floor as SignedBy"
    ~must_codes:[ "PASC-P5-E005" ] integer_const_as_signer_source

(* Default case arm still fail-closes (PASC-P5-E020). *)
let test_default_case_arm_fail_closes _ =
  assert_fail_closed ~label:"else default case arm"
    ~must_codes:[ "PASC-P5-E020" ] default_arm_source

(* Unsupported require in a third arm still PASC-P5-E022. *)
let test_unsupported_third_arm_fail_closes _ =
  assert_fail_closed ~label:"unsupported require in Wait arm"
    ~must_codes:[ "PASC-P5-E022" ] unsupported_third_arm_source

let suite =
  "gen3-aliases-control"
  >::: [ "Go/Stop/Wait compiles and dispatches on constructor tags 0/1/2"
         >:: test_go_stop_wait_compiles_and_dispatches_on_tags;
         "Integer const Floor + PKH Owner compiles; early time rejects"
         >:: test_integer_const_validity_floor;
         "two-arm vault with declared record still compiles"
         >:: test_two_arm_vault_record_still_compiles;
         "unknown const name as integer operand fail-closes"
         >:: test_unknown_const_name_fail_closes;
         "integer const used as SignedBy operand fail-closes"
         >:: test_integer_const_used_as_signer_fail_closes;
         "default case arm fail-closes PASC-P5-E020"
         >:: test_default_case_arm_fail_closes;
         "unsupported require in third arm fail-closes PASC-P5-E022"
         >:: test_unsupported_third_arm_fail_closes ]

let () = run_test_tt_main suite
