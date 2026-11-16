(* B1 — The flat datum-signer lowering enforces the declared record's
   constructor/arity boundary, exactly like the case path. A flat
   [SignedBy(Datum.x)] body over a two-field record accepts only
   [Constr 0 [bytes; int]] datums carrying the signer; wrong tag,
   missing field, and extra field reject. A wrong-kind UNREAD field at
   the declared arity is accepted — the case path's existing rule (the
   arity gate passes and the unread field is never decoded), a disclosed
   accepted class under the decoding-strictness decision.

   FAM-1 retirement (lane 88 r9): the older-route spelling below
   ([program FlatSigner; params Context / purpose spending / type X
   record ... end;]) retires at the product route with located 1:1
   [PASC-SURFACE-RETIRED] and no artifact. The locked twin keeps every
   verdicts on the locked twin: like the case path, the locked datum
   cast only decodes the fields the body reads, so a wrong-kind unread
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

(* FAM-1 retirement (lane 88 r9): [src] is an older-route program. It
   must fail at the public CLI with located 1:1 [PASC-SURFACE-RETIRED]
   and produce no artifact. *)
let cli_path () =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when p <> "" && Sys.file_exists p -> p
  | _ ->
      let rec loop directory =
        if Sys.file_exists (Filename.concat directory "dune-project") then
          directory
        else
          let parent = Filename.dirname directory in
          if parent = directory then
            failwith
              "PASCARD_PUBLIC_CLI unset and project root not found — run \
               via @test/pascard/runtest"
          else loop parent
      in
      let root = loop (Filename.dirname Sys.executable_name) in
      let candidate =
        Filename.concat root "_build/default/src/pascard/pascard_main.exe"
      in
      if Sys.file_exists candidate then candidate
      else
        failwith
          "PASCARD_PUBLIC_CLI unset and pascard_main.exe not built — run \
           via @test/pascard/runtest"

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let assert_cli_retired ~label src =
  let cli = cli_path () in
  let src_path = Filename.temp_file "flat_signer_ret" ".pascard" in
  let oc = open_out_bin src_path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc src);
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let uplc_path = Filename.temp_file "flat_signer_ret" ".uplc" in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      let out_path = Filename.temp_file "flat_signer_ret" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s -o %s >%s 2>&1" (Filename.quote cli)
             (Filename.quote src_path) (Filename.quote uplc_path)
             (Filename.quote out_path))
      in
      let log =
        let ic = open_in_bin out_path in
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      (try Sys.remove out_path with Sys_error _ -> ());
      let no_uplc = not (Sys.file_exists uplc_path) in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": no artifact, got: " ^ log) no_uplc;
      assert_bool
        (label ^ ": must carry [PASC-SURFACE-RETIRED], got: " ^ log)
        (contains log "[PASC-SURFACE-RETIRED]");
      assert_bool (label ^ ": located at 1:1, got: " ^ log)
        (contains log ":1:1:"))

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

(* Older-route spelling: retired (FAM-1). Kept as the retire-pin subject;
   every verdict below runs on the locked twin. *)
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

(* FAM-1 retirement: the older-route spelling fails at the product
   route with located 1:1 PASC-SURFACE-RETIRED and no artifact. *)
let test_older_route_retired _ =
  assert_cli_retired ~label:"flat signer older route"
    retired_flat_signer_source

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
         "older route retires PASC-SURFACE-RETIRED"
         >:: test_older_route_retired ]

let () = run_test_tt_main suite
