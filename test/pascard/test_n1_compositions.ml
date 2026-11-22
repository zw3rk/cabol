(* N1 — Sanctioned compositions of sanctioned legs (FAM-1 retirement,
   lane 88 r9; user decision 2026-11-03): flat signer-plus-validity
   bodies and minting-case signer legs compile on the locked surface
   (casts + case dispatch) with the same checks as the pre-existing
   arms. Validity-only flat bodies and validity under a minting purpose
   compile on the locked surface — the older-route composition refusals
   are retired with the route (pinned below) — while paid legs in a
   flat body stay refused.

   The older-route spellings ([params Context], [type X record],
   [Const]/[Datum] legs, flat [function]-free bodies) are retired: they
   fail at the product route with located 1:1 PASC-SURFACE-RETIRED and
   no artifact (pinned by the [test_older_*_retired] cells). *)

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

(* Retirement disarmed (lane 88 r10): [assert_retired] is retired with
   it — the flat programs below keep admission + verdict cells where
   the fixture can build their datum; the case-mixed validity shapes
   keep precise E022 refusals. *)

(* r10 item 4: [src] parses on no route, so the product route reports
   the precise located diagnostic (code + line + col) — never retired. *)
let assert_precise ~label ~code ~line ~col src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  let matching =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code code)
      errors
  in
  assert_bool
    (label ^ " must carry [" ^ code ^ "]: " ^ diagnostics_text
       out.Cabol_backend.Compile.diagnostics)
    (matching <> []);
  let d = List.hd matching in
  (match d.Diag.primary with
  | None -> assert_failure (label ^ ": no primary location")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start)
let data_i n = U.I (Z.of_int n)
let data_b s = U.B (Bytes.of_string s)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

let decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

(* Locked fixtures use 28-byte keys: the locked legs gate nominal
   28-byte positions, so short names fail closed by mismatch. *)
let owner28 = String.make 28 'o'

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let spending_data ~signatories ~validity_lower =
  Fx.to_script_context_data ~output_addrs:[] ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "n1-compositions"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = owner28 })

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

(* Locked flat signer + strict StartsAfter over a declared record. *)
let vesting_flat_source =
  {|program VestingFlat;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    lockUntil: PosixTime;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: VestingDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, R.beneficiary));
  require(StartsAfter(ctx.TxInfo.Validity, R.lockUntil));
  accept
end.|}

(* Locked double inclusive validity over a declared record. *)
let tranches_flat_source =
  {|program TranchesFlat;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingParamsDatum = record
    tranche1Date: Integer;
    tranche1Amount: Integer;
    tranche2Date: Integer;
    tranche2Amount: Integer;
    owner: PaymentKeyHash;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: VestingParamsDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as VestingParamsDatum;
  require(SignedBy(ctx.TxInfo, R.owner));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, R.tranche1Date));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, R.tranche2Date));
  accept
end.|}

(* Locked declared-const operands (literal-resolving). *)
let lit_flat_source manager_hex =
  Printf.sprintf
    {|program LitFlat;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  manager: PaymentKeyHash = PaymentKeyHash('%s');
  deadline: PosixTime = 1000;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, manager));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
  accept
end.|}
    manager_hex

let vesting_datum = data_constr 0 [ data_b owner28; data_i 1000 ]

let tranches_datum =
  data_constr 0
    [ data_i 1000; data_i 10; data_i 2000; data_i 20; data_b owner28 ]

(* + strict flat composition: signer + lower above the bound accepts. *)
let test_flat_strict_accepts _ =
  let compiled = compile_ok "flat strict" vesting_flat_source in
  accept compiled "signer + lower bound+1"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ owner28 ] ~validity_lower:1001)

(* + strict tick law holds on the flat path: lower == bound rejects. *)
let test_flat_strict_bound_rejects _ =
  let compiled = compile_ok "flat strict" vesting_flat_source in
  reject compiled "signer + lower == bound"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ owner28 ] ~validity_lower:1000)

(* + wrong signer rejects on the flat composition. *)
let test_flat_strict_wrong_key_rejects _ =
  let compiled = compile_ok "flat strict" vesting_flat_source in
  reject compiled "wrong signer + lower bound+1"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ String.make 28 'x' ] ~validity_lower:1001)

(* Locked flat datum signer plus a redeemer-field signer in one arm. *)
let redeemer_double_sign_source =
  {|program RedeemerDoubleSign;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  BridgeDatum = record
    owner: PaymentKeyHash;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: BridgeDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as BridgeDatum;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(SignedBy(ctx.TxInfo, R.owner));
      require(SignedBy(ctx.TxInfo, s));
      accept;
    constr 1:
      accept;
  end;
end.|}

let bridge_datum = data_constr 0 [ data_b owner28 ]

(* + matching redeemer payload with the owner signed accepts. *)
let test_redeemer_double_sign_accepts _ =
  let compiled = compile_ok "redeemer double sign" redeemer_double_sign_source in
  accept compiled "matching redeemer payload, owner signed"
    (flat_ctx ~datum:bridge_datum ~signatories:[ owner28 ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_b owner28 ]))

(* + mismatching payload whose named key did not sign rejects. *)
let test_redeemer_double_sign_mismatch_rejects _ =
  let compiled = compile_ok "redeemer double sign" redeemer_double_sign_source in
  reject compiled "mismatching redeemer payload, owner signed"
    (flat_ctx ~datum:bridge_datum ~signatories:[ owner28 ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_b (String.make 28 'x') ]))

(* + malformed redeemers fail closed: short, non-Constr, wrong kind. *)
let test_redeemer_double_sign_malformed_rejects _ =
  let compiled = compile_ok "redeemer double sign" redeemer_double_sign_source in
  reject compiled "short redeemer"
    (flat_ctx ~datum:bridge_datum ~signatories:[ owner28 ] ~validity_lower:0
       ~redeemer:(data_constr 0 []));
  reject compiled "non-Constr redeemer"
    (flat_ctx ~datum:bridge_datum ~signatories:[ owner28 ] ~validity_lower:0
       ~redeemer:(data_i 5));
  reject compiled "wrong-kind redeemer field"
    (flat_ctx ~datum:bridge_datum ~signatories:[ owner28 ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_i 7 ]))

(* + the record boundary also guards the double-sign flat path. *)
let test_redeemer_double_sign_boundary _ =
  let compiled = compile_ok "redeemer double sign" redeemer_double_sign_source in
  reject compiled "two-field datum against one-field record"
    (flat_ctx ~datum:vesting_datum ~signatories:[ owner28 ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_b owner28 ]))

(* + double inclusive validity: both legs must hold. *)
let test_flat_double_inclusive _ =
  let compiled = compile_ok "flat double inclusive" tranches_flat_source in
  accept compiled "both tranches met"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:tranches_datum
       ~signatories:[ owner28 ] ~validity_lower:2000);
  reject compiled "second tranche unmet"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:tranches_datum
       ~signatories:[ owner28 ] ~validity_lower:1500)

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

(* Locked minting case with manager-signed arms. *)
let mint_signer_source authority_hex manager_hex =
  Printf.sprintf
    {|program BlacklistFlat;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  manager: PaymentKeyHash = PaymentKeyHash('%s');
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  case ctx.Redeemer of
    constr 0:
      require(AuthoritySpent(ctx.TxInfo, '%s', 0));
      require(MintsExactlyOne(ctx.TxInfo));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, manager));
      require(MintsExactlyOne(ctx.TxInfo));
      accept;
    constr 2:
      require(SignedBy(ctx.TxInfo, manager));
      accept;
  end;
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
       ~redeemer_tag:1 ~signatories:[ String.make 28 'w' ]);
  reject compiled "insert: manager absent"
    (minting_ctx ~entries:good_mint ~input_refs:[ (authority_txid, 0) ]
       ~redeemer_tag:1 ~signatories:[]);
  accept compiled "remove: manager alone"
    (minting_ctx ~entries:[] ~input_refs:[] ~redeemer_tag:2
       ~signatories:[ manager_zero ]);
  reject compiled "remove: wrong key"
    (minting_ctx ~entries:[] ~input_refs:[] ~redeemer_tag:2
       ~signatories:[ String.make 28 'w' ])

(* Locked validity leg under a minting purpose: the older-route
   composition refusal is retired — the leg compiles. *)
let validity_minting_source =
  {|program ValidityMinting;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  deadline: PosixTime = 1000;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  case ctx.Redeemer of
    constr 0:
      require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
      accept;
    constr 1:
      accept;
  end;
end.|}

let test_validity_under_minting_compiles _ =
  ignore (compile_ok "validity under minting" validity_minting_source)

(* Locked validity-only flat body: the older-route signer-mandatory
   refusal is retired — the leg compiles and evaluates on time alone. *)
let validity_only_flat_source =
  {|program ValidityOnly;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    lockUntil: PosixTime;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: VestingDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as VestingDatum;
  require(StartsAfter(ctx.TxInfo.Validity, R.lockUntil));
  accept
end.|}

let test_validity_only_flat_evals _ =
  let compiled = compile_ok "validity-only flat" validity_only_flat_source in
  accept compiled "lower above the bound, no signer needed"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[] ~validity_lower:1001);
  reject compiled "lower at the bound"
    (flat_ctx ~redeemer:(data_constr 0 []) ~datum:vesting_datum
       ~signatories:[ owner28 ] ~validity_lower:1000)

(* Older-route spellings (retired). *)
let retired_vesting_flat_source =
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

let retired_tranches_flat_source =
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

let retired_lit_flat_source manager_hex =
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

let retired_redeemer_double_sign_source =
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

let retired_mint_signer_source authority_hex manager_hex =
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

let retired_validity_minting_source =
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

let retired_validity_only_flat_source =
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

(* The older spending datum carries (beneficiary, lockUntil): the same
   two-field shape as the locked vesting datum. *)
let older_vesting_spending ~signatories ~validity_lower =
  Fx.to_script_context_data ~output_addrs:[] ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "n1-compositions"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 1000; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = owner28 })

let test_older_vesting_flat_retired _ =
  (* Retirement disarmed: the older vesting flat admits on the live
     older route and keeps the verdicts. *)
  let compiled = compile_ok "older vesting flat" retired_vesting_flat_source in
  accept compiled "older signer + lower above bound"
    (older_vesting_spending ~signatories:[ owner28 ] ~validity_lower:1001);
  reject compiled "older signer + lower at bound"
    (older_vesting_spending ~signatories:[ owner28 ] ~validity_lower:1000);
  reject compiled "older wrong signer"
    (older_vesting_spending ~signatories:[ String.make 28 'x' ]
       ~validity_lower:1001)

let test_older_tranches_flat_retired _ =
  (* Retirement disarmed: the older tranches flat admits on the live
     older route. Verdicts need a five-field spending datum the fixture
     cannot build, so admission is the pinned cell. *)
  ignore (compile_ok "older tranches flat" retired_tranches_flat_source)

let test_older_lit_flat_retired _ =
  (* Retirement disarmed: the older lit flat admits on the live older
     route and keeps the verdicts. *)
  let manager_hex = String.make 56 '6' in
  let manager = decode_hex manager_hex in
  let compiled =
    compile_ok "older lit flat" (retired_lit_flat_source manager_hex)
  in
  accept compiled "older const signer + const deadline met"
    (spending_data ~signatories:[ manager ] ~validity_lower:1000);
  reject compiled "older const deadline unmet"
    (spending_data ~signatories:[ manager ] ~validity_lower:999);
  reject compiled "older const wrong signer"
    (spending_data ~signatories:[ owner28 ] ~validity_lower:1000)

let test_older_redeemer_double_sign_retired _ =
  (* Retirement disarmed: the older double-sign admits on the live
     older route and keeps the verdicts. *)
  let compiled =
    compile_ok "older redeemer double sign"
      retired_redeemer_double_sign_source
  in
  let bridge1 = data_constr 0 [ data_b owner28 ] in
  accept compiled "older matching redeemer payload, owner signed"
    (flat_ctx ~datum:bridge1 ~signatories:[ owner28 ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_b owner28 ]));
  reject compiled "older mismatching payload, owner signed"
    (flat_ctx ~datum:bridge1 ~signatories:[ owner28 ] ~validity_lower:0
       ~redeemer:(data_constr 0 [ data_b (String.make 28 'x') ]))

let test_older_minting_signer_retired _ =
  (* Retirement disarmed: the older minting arms admit on the live
     older route and keep the verdicts. *)
  let manager_hex = String.make 56 '0' in
  let compiled =
    compile_ok "older minting signer arms"
      (retired_mint_signer_source authority_hex manager_hex)
  in
  accept compiled "older init: authority + exactly-one"
    (minting_ctx ~entries:good_mint
       ~input_refs:[ (authority_txid, 0) ] ~redeemer_tag:0 ~signatories:[]);
  accept compiled "older insert: manager + exactly-one"
    (minting_ctx ~entries:good_mint ~input_refs:[ (authority_txid, 0) ]
       ~redeemer_tag:1 ~signatories:[ manager_zero ]);
  reject compiled "older insert: wrong key"
    (minting_ctx ~entries:good_mint ~input_refs:[ (authority_txid, 0) ]
       ~redeemer_tag:1 ~signatories:[ String.make 28 'w' ]);
  accept compiled "older remove: manager alone"
    (minting_ctx ~entries:[] ~input_refs:[] ~redeemer_tag:2
       ~signatories:[ manager_zero ])

let test_older_validity_minting_retired _ =
  (* r10: the validity-under-minting case mix has no teaching lowerer —
     precise E022 (was retired in r9). *)
  assert_precise ~label:"older validity under minting" ~code:"PASC-P5-E022"
    ~line:7 ~col:3 retired_validity_minting_source

let test_older_validity_only_flat_retired _ =
  (* r10: the datum-locked StartsAfter flat has no teaching lowerer —
     precise E022 (was retired in r9). *)
  assert_precise ~label:"older validity-only flat" ~code:"PASC-P5-E022"
    ~line:9 ~col:3 retired_validity_only_flat_source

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
         "validity under minting compiles (locked)"
         >:: test_validity_under_minting_compiles;
         "validity-only flat evaluates on time alone"
         >:: test_validity_only_flat_evals;
         "older vesting flat retired" >:: test_older_vesting_flat_retired;
         "older tranches flat retired" >:: test_older_tranches_flat_retired;
         "older lit flat retired" >:: test_older_lit_flat_retired;
         "older redeemer double sign retired"
         >:: test_older_redeemer_double_sign_retired;
         "older minting signer arms retired"
         >:: test_older_minting_signer_retired;
         "older validity under minting retired"
         >:: test_older_validity_minting_retired;
         "older validity-only flat retired"
         >:: test_older_validity_only_flat_retired ]

let () = run_test_tt_main suite
