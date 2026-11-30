(* B1 — The flat datum-signer lowering enforces the declared record's
   constructor/arity boundary, exactly like the case path. A flat
   [SignedBy(Datum.x)] body over a two-field record accepts only
   [Constr 0 [bytes; int]] datums carrying the signer; wrong tag,
   missing field, and extra field reject. A wrong-kind UNREAD field at
   the declared arity is accepted — the case path's existing rule (the
   arity gate passes and the unread field is never decoded), a disclosed
   accepted class under the decoding-strictness decision.

   FAM-1 retirement disarmed (lane 88 r10): the older-route spelling
   below ([program FlatSigner; params Context / purpose spending /
   type X record ... end;]) admits on the live older route and keeps
   every verdict of the locked twin: like the case path, the datum
   read only decodes the fields the body reads, so a wrong-kind unread
   field still accepts. The beneficiary key length is enforced (28
   bytes), so the battery carries decoded keys. *)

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

let data_i n = U.I (Z.of_int n)
let data_b s = U.B (Bytes.of_string s)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let spending_data ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "flat-signer-boundary"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "ben" })

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let ctx ~datum ~signatories =
  spending_data ~signatories ~validity_lower:0 ~outputs:[]
  |> with_redeemer_and_script_info ~redeemer:(data_constr 0 [])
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

(* Older-route spelling: retired at the product route (lane 88 r22).
   Every verdict below runs on the locked twin. *)
let retired_flat_signer_source =
  {|program FlatSigner;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  accept
end.|}

(* Locked twin: Pascal record + SpendingScript/Datum casts. Field types
   are validated eagerly by the cast: the beneficiary must be 28 bytes,
   the deadline an int. *)
let flat_signer_source =
  {|program FlatSigner;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: Integer;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  accept
end.|}

(* 28-byte owner/other keys: the locked cast enforces key length, so the
   battery carries decoded keys rather than the short teaching names. *)
let decode_hex hex =
  let n = String.length hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))

let owner_key =
  Bytes.to_string
    (decode_hex
       "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b")
let other_key =
  Bytes.to_string
    (decode_hex
       "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3")

let good_datum = data_constr 0 [ data_b owner_key; data_i 2000 ]
let wrong_tag_datum = data_constr 99 [ data_b owner_key; data_i 2000 ]
let missing_field_datum = data_constr 0 [ data_b owner_key ]
let extra_field_datum = data_constr 0 [ data_b owner_key; data_i 2000; data_i 7 ]
let wrong_kind_unread_datum = data_constr 0 [ data_b owner_key; data_b "junk" ]
let wrong_kind_read_datum = data_constr 0 [ data_i 7; data_i 2000 ]

(* + well-formed datum with the signer present accepts. *)
let test_well_formed_accepts _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  accept compiled "well-formed datum, signer present"
    (ctx ~datum:good_datum ~signatories:[ owner_key ])

(* + well-formed datum without the signer rejects. *)
let test_wrong_signer_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "well-formed datum, wrong signer"
    (ctx ~datum:good_datum ~signatories:[ other_key ])

(* + wrong constructor tag rejects even when field 0 reads. *)
let test_wrong_tag_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "wrong datum tag"
    (ctx ~datum:wrong_tag_datum ~signatories:[ owner_key ])

(* + missing deadline field rejects. *)
let test_missing_field_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "missing deadline field"
    (ctx ~datum:missing_field_datum ~signatories:[ owner_key ])

(* + extra trailing field rejects (exact-arity gate, like the case path). *)
let test_extra_field_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "extra trailing field"
    (ctx ~datum:extra_field_datum ~signatories:[ owner_key ])

(* + wrong-kind UNREAD field at the declared arity accepts: the arity
   gate passes and the locked body never decodes the deadline (lazy
   field decode, same rule as the case path). *)
let test_wrong_kind_unread_accepts _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  accept compiled "wrong-kind unread deadline"
    (ctx ~datum:wrong_kind_unread_datum ~signatories:[ owner_key ])

(* + wrong-kind READ field (signer slot) rejects. *)
let test_wrong_kind_read_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "wrong-kind signer field"
    (ctx ~datum:wrong_kind_read_datum ~signatories:[ owner_key ])

(* Lane 88 r22: the older-route spelling is not the locked surface,
   so the product route retires it with the single located retirement
   diagnostic and no artifact. The boundary verdicts live on the locked
   twin above. *)
let retire_code = "PASC-SURFACE-RETIRED"

let retire_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let test_older_route_retired _ =
  let out = compile retired_flat_signer_source in
  assert_equal ~msg:"older flat signer produces no artifact" None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:"older flat signer: exactly one Error diagnostic"
    ~printer:string_of_int 1 (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:"older flat signer: the retirement diagnostic"
    ~printer:(fun s -> s) retire_code d.Diag.code;
  assert_equal ~msg:"older flat signer: the retirement message"
    ~printer:(fun s -> s) retire_message d.Diag.message;
  match d.Diag.primary with
  | None -> assert_failure "older flat signer: retire diagnostic unlocated"
  | Some loc ->
      assert_equal ~msg:"older flat signer: primary line"
        ~printer:string_of_int 1 loc.Diag.line_start;
      assert_equal ~msg:"older flat signer: primary col start"
        ~printer:string_of_int 1 loc.Diag.col_start;
      assert_equal ~msg:"older flat signer: primary col end"
        ~printer:string_of_int 2 loc.Diag.col_end

let suite =
  "flat-signer-datum-boundary"
  >::: [ "well-formed datum with signer accepts" >:: test_well_formed_accepts;
         "well-formed datum with wrong signer rejects"
         >:: test_wrong_signer_rejects;
         "wrong datum tag rejects" >:: test_wrong_tag_rejects;
         "missing deadline field rejects" >:: test_missing_field_rejects;
         "extra trailing field rejects" >:: test_extra_field_rejects;
         "wrong-kind unread field accepts (case-path rule)"
         >:: test_wrong_kind_unread_accepts;
         "wrong-kind read field rejects" >:: test_wrong_kind_read_rejects;
         "older route retires with the single retirement diagnostic"
         >:: test_older_route_retired ]

let () = run_test_tt_main suite
