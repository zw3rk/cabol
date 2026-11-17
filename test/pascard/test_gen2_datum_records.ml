(* GEN-2 — Datum field indices come from a user-declared record, not a
   frozen vault/HTLC English ABI table (FAM-1 retirement, lane 88 r9).

   Locked field reads go through a declared in-file record opened by a
   cast ([R := Spend.Datum as Box]); declaration order owns the Constr
   indices. A bare [Datum] root with no bound datum var is refused
   ([PASC-EP-E008]); so is a field the record does not declare.

   The older-route record spellings ([type Box record]) admit on the
   live older route and keep the locked verdicts; [Datum.*] with no
   record declared or an unknown field keeps the precise located
   [PASC-P5-E023] refusal (pinned by the [test_older_*] cells). *)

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

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let rec loop i =
    if i + String.length n > String.length h then false
    else if String.sub h i (String.length n) = n then true
    else loop (i + 1)
  in
  String.length n = 0 || loop 0

(* r10 item 4: [src] parses on no route, so the product route reports
   the precise located diagnostics (code + every (line, col)) — never
   the retired diagnostic. *)
let assert_precise_multi ~label ~code ~locs src =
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
  let got =
    List.filter_map
      (fun (d : Diag.t) ->
        match d.Diag.primary with
        | None -> assert_failure (label ^ ": no primary location")
        | Some loc -> Some (loc.Diag.line_start, loc.Diag.col_start))
      matching
  in
  assert_equal ~msg:(label ^ ": locations")
    ~printer:(fun l ->
      String.concat ";"
        (List.map (fun (ln, c) -> Printf.sprintf "%d:%d" ln c) l))
    (List.sort compare locs) (List.sort compare got)

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

(* Locked legs gate nominal 28-byte keys; short names fail closed. *)
let owner28 = String.make 28 'o'
let ben28 = String.make 28 'b'
let cust28 = String.make 28 'c'

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let spending_data ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "gen2-datum-records"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = ben28 })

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

let ctx ~redeemer ~datum ~signatories ~validity_lower ~outputs =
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

let go_redeemer = data_constr 0 []
let stop_redeemer = data_constr 1 []
let claim_redeemer = data_constr 0 []
let cancel_redeemer = data_constr 1 []

(* Locked Box record: owner is field 0, unlock is field 1. *)
let box_source =
  {|program Box;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  Box = record
    owner: PaymentKeyHash;
    unlock: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: Box;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as Box;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, R.owner));
      require(StartsAtOrAfter(ctx.TxInfo.Validity, R.unlock));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, R.owner));
      accept;
  end;
end.|}

(* Locked bare Datum root with no bound datum var: fail-closed. *)
let no_record_owner_source =
  {|program Box;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, Datum.owner));
      require(StartsAtOrAfter(ctx.TxInfo.Validity, Datum.unlock));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, Datum.owner));
      accept;
  end;
end.|}

let no_record_beneficiary_source =
  {|program VaultNoRecord;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, Datum.beneficiary));
      require(StartsAtOrAfter(ctx.TxInfo.Validity, Datum.deadline));
      require(ValuePaidToAtLeast(ctx.TxInfo, Datum.beneficiary, Datum.minimum));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, Datum.custodian));
      accept;
  end;
end.|}

(* Locked four-field vault record in vault order. *)
let vault_record_source =
  {|program VaultRecord;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VaultDatum = record
    beneficiary: PaymentKeyHash;
    custodian: PaymentKeyHash;
    deadline: Integer;
    minimum: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: VaultDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as VaultDatum;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, R.beneficiary));
      require(StartsAtOrAfter(ctx.TxInfo.Validity, R.deadline));
      require(ValuePaidToAtLeast(ctx.TxInfo, R.beneficiary, R.minimum));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, R.custodian));
      accept;
  end;
end.|}

(* Locked unknown field on a declared record. *)
let missing_field_source =
  {|program BoxMissing;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  Box = record
    owner: PaymentKeyHash;
    unlock: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: Box;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as Box;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, R.missing));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, R.owner));
      accept;
  end;
end.|}

(* Locked swapped record: unlock is 0, owner is 1. *)
let swapped_record_source =
  {|program SwappedBox;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  Box = record
    unlock: Integer;
    owner: PaymentKeyHash;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: Box;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as Box;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, R.owner));
      require(StartsAtOrAfter(ctx.TxInfo.Validity, R.unlock));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, R.owner));
      accept;
  end;
end.|}

(* Older-route spellings (retired). *)
let retired_box_source =
  {|program Box;
params Context
type Box record
  owner: PaymentKeyHash;
  unlock: Integer;
end;
type Action = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Datum.owner);
    require Context.Validity.StartsAtOrAfter(Datum.unlock);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.|}

let retired_no_record_owner_source =
  {|program Box;
params Context
type Action = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Datum.owner);
    require Context.Validity.StartsAtOrAfter(Datum.unlock);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.|}

let retired_no_record_beneficiary_source =
  {|program VaultNoRecord;
params Context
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

let retired_vault_record_source =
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

let retired_missing_field_source =
  {|program BoxMissing;
params Context
type Box record
  owner: PaymentKeyHash;
  unlock: Integer;
end;
type Action = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Datum.missing);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.|}

let retired_swapped_record_source =
  {|program SwappedBox;
params Context
type Box record
  unlock: Integer;
  owner: PaymentKeyHash;
end;
type Action = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Datum.owner);
    require Context.Validity.StartsAtOrAfter(Datum.unlock);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.|}

let box_datum ?(owner = owner28) ?(unlock = 1000) () =
  data_constr 0 [ U.B (Bytes.of_string owner); data_i unlock ]

let swapped_datum ?(unlock = 1000) ?(owner = owner28) () =
  data_constr 0 [ data_i unlock; U.B (Bytes.of_string owner) ]

let vault_datum ?(ben = ben28) ?(cust = cust28) ?(deadline = 1000)
    ?(minimum = 40) () =
  data_constr 0
    [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust);
      data_i deadline; data_i minimum ]

let box_ctx ~redeemer ~datum ~signatories ~validity_lower =
  ctx ~redeemer ~datum ~signatories ~validity_lower ~outputs:[ (owner28, 40) ]

let vault_ctx ~redeemer ~signatories ~validity_lower ~outputs =
  ctx ~redeemer ~datum:(vault_datum ()) ~signatories ~validity_lower ~outputs

let error_diagnostics out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let assert_fail_closed_located ~label ~must_mention src =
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
  let located =
    List.exists
      (fun (d : Diag.t) -> Option.is_some d.Diag.primary)
      errors
  in
  assert_bool (label ^ " must be located: " ^ text) located;
  assert_bool
    (label ^ " must name the source field or the binding: " ^ text)
    (List.exists (fun needle -> contains_ci text needle) must_mention)

(* − Datum root with no bound datum var fails closed (no record to save it). *)
let test_datum_owner_without_record _ =
  assert_fail_closed_located ~label:"Datum root with no bound datum var"
    ~must_mention:[ "datum"; "bound" ] no_record_owner_source

(* − Datum.beneficiary with no bound datum var fails closed as well. *)
let test_datum_beneficiary_without_record _ =
  assert_fail_closed_located ~label:"Datum.beneficiary with no bound datum var"
    ~must_mention:[ "datum"; "bound" ] no_record_beneficiary_source

(* + Box record: owner is Constr 0 field 0, unlock is field 1. *)
let test_box_record_owner_unlock_eval _ =
  let compiled = compile_ok "Box owner/unlock record" box_source in
  assert_equal ~msg:"Box residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "Box produced UPLC" (String.length compiled.Arts.uplc_text > 0);
  let datum = box_datum () in
  accept compiled "Go + owner signer + time"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ owner28 ]
       ~validity_lower:1000);
  reject compiled "Go + wrong signer"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ String.make 28 'x' ]
       ~validity_lower:1000);
  reject compiled "Go + owner but early time"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ owner28 ]
       ~validity_lower:999);
  accept compiled "Stop + owner signer"
    (box_ctx ~redeemer:stop_redeemer ~datum ~signatories:[ owner28 ]
       ~validity_lower:0);
  reject compiled "Stop + wrong signer"
    (box_ctx ~redeemer:stop_redeemer ~datum ~signatories:[ String.make 28 'x' ]
       ~validity_lower:0);
  (* A frozen beneficiary/deadline layout would read index 0 as bytes owner
     and index 2 as the deadline; this 2-field Constr must be the layout. *)
  reject compiled "Go must not treat a 4-field vault datum as Box"
    (box_ctx ~redeemer:go_redeemer ~datum:(vault_datum ~ben:owner28 ())
       ~signatories:[ owner28 ] ~validity_lower:1000)

(* + declaration order owns indices: unlock is 0, owner is 1. *)
let test_swapped_record_order _ =
  let compiled = compile_ok "swapped unlock/owner record" swapped_record_source in
  let datum = swapped_datum () in
  accept compiled "Go + owner at index 1, unlock at index 0"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ owner28 ]
       ~validity_lower:1000);
  reject compiled "Go + owner bytes in the unlock slot must not sign"
    (box_ctx ~redeemer:go_redeemer
       ~datum:(data_constr 0 [ U.B (Bytes.of_string owner28); data_i 1000 ])
       ~signatories:[ owner28 ] ~validity_lower:1000)

(* + four-field record in vault order still evals as Constr 0 [ben; cust; deadline; min]. *)
let test_four_field_vault_record_eval _ =
  let compiled = compile_ok "four-field vault record" vault_record_source in
  assert_equal ~msg:"vault-record residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "Claim signer index 0, paid index 0, deadline 2, minimum 3"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ ben28 ]
       ~validity_lower:1000 ~outputs:[ (ben28, 40) ]);
  reject compiled "Claim must not treat custodian as the Claim signer"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ cust28 ]
       ~validity_lower:1000 ~outputs:[ (ben28, 40) ]);
  reject compiled "Claim early time"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ ben28 ]
       ~validity_lower:999 ~outputs:[ (ben28, 40) ]);
  reject compiled "Claim underpaid"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ ben28 ]
       ~validity_lower:1000 ~outputs:[ (ben28, 39) ]);
  accept compiled "Cancel signer index 1"
    (vault_ctx ~redeemer:cancel_redeemer ~signatories:[ cust28 ]
       ~validity_lower:0 ~outputs:[ (ben28, 0) ]);
  reject compiled "Cancel must not treat beneficiary as the Cancel signer"
    (vault_ctx ~redeemer:cancel_redeemer ~signatories:[ ben28 ]
       ~validity_lower:0 ~outputs:[ (ben28, 0) ])

(* − Datum.missing on a declared record is a located unknown-field error. *)
let test_unknown_field_on_declared_record _ =
  assert_fail_closed_located ~label:"Datum.missing on declared record"
    ~must_mention:[ "missing" ] missing_field_source

(* Retirement disarmed: the older-route record spellings admit on the
   live older route and keep the locked verdicts. *)
let test_older_box_retired _ =
  let compiled = compile_ok "older Box record" retired_box_source in
  assert_equal ~msg:"older Box residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let datum = box_datum () in
  accept compiled "older Go + owner signer + time"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ owner28 ]
       ~validity_lower:1000);
  reject compiled "older Go + wrong signer"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ String.make 28 'x' ]
       ~validity_lower:1000);
  reject compiled "older Go + owner but early time"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ owner28 ]
       ~validity_lower:999);
  accept compiled "older Stop + owner signer"
    (box_ctx ~redeemer:stop_redeemer ~datum ~signatories:[ owner28 ]
       ~validity_lower:0);
  reject compiled "older Stop + wrong signer"
    (box_ctx ~redeemer:stop_redeemer ~datum ~signatories:[ String.make 28 'x' ]
       ~validity_lower:0);
  reject compiled "older Go must not treat a 4-field vault datum as Box"
    (box_ctx ~redeemer:go_redeemer ~datum:(vault_datum ~ben:owner28 ())
       ~signatories:[ owner28 ] ~validity_lower:1000)

let test_older_no_record_owner_retired _ =
  (* r10 item 4: parses nowhere (no record declared) → precise E023s. *)
  assert_precise_multi ~label:"older Datum.owner without record"
    ~code:"PASC-P5-E023"
    ~locs:[ (7, 39); (8, 52); (12, 39) ]
    retired_no_record_owner_source

let test_older_no_record_beneficiary_retired _ =
  (* r10 item 4: parses nowhere (no record declared) → precise E023s. *)
  assert_precise_multi ~label:"older Datum.beneficiary without record"
    ~code:"PASC-P5-E023"
    ~locs:[ (7, 39); (8, 5); (9, 68); (9, 49); (13, 39) ]
    retired_no_record_beneficiary_source

let test_older_vault_retired _ =
  let compiled = compile_ok "older vault record" retired_vault_record_source in
  assert_equal ~msg:"older vault-record residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "older Claim signer index 0, paid index 0, deadline 2, minimum 3"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ ben28 ]
       ~validity_lower:1000 ~outputs:[ (ben28, 40) ]);
  reject compiled "older Claim must not treat custodian as the Claim signer"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ cust28 ]
       ~validity_lower:1000 ~outputs:[ (ben28, 40) ]);
  reject compiled "older Claim early time"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ ben28 ]
       ~validity_lower:999 ~outputs:[ (ben28, 40) ]);
  reject compiled "older Claim underpaid"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ ben28 ]
       ~validity_lower:1000 ~outputs:[ (ben28, 39) ]);
  accept compiled "older Cancel signer index 1"
    (vault_ctx ~redeemer:cancel_redeemer ~signatories:[ cust28 ]
       ~validity_lower:0 ~outputs:[ (ben28, 0) ])

let test_older_missing_field_retired _ =
  (* r10 item 4: parses nowhere (unknown field) → precise E023. *)
  assert_precise_multi ~label:"older missing field" ~code:"PASC-P5-E023"
    ~locs:[ (11, 39) ] retired_missing_field_source

let test_older_swapped_record_retired _ =
  let compiled =
    compile_ok "older swapped unlock/owner record" retired_swapped_record_source
  in
  let datum = swapped_datum () in
  accept compiled "older Go + owner at index 1, unlock at index 0"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ owner28 ]
       ~validity_lower:1000);
  reject compiled "older Go + owner bytes in the unlock slot must not sign"
    (box_ctx ~redeemer:go_redeemer
       ~datum:(data_constr 0 [ U.B (Bytes.of_string owner28); data_i 1000 ])
       ~signatories:[ owner28 ] ~validity_lower:1000)

let suite =
  "gen2-datum-records"
  >::: [ "Datum root with no bound datum var fail-closes, no vault residual"
         >:: test_datum_owner_without_record;
         "Datum.beneficiary with no bound datum var fail-closes"
         >:: test_datum_beneficiary_without_record;
         "Box record owner/unlock compiles and evals Constr 0 [owner; unlock]"
         >:: test_box_record_owner_unlock_eval;
         "record declaration order owns Constr indices (unlock then owner)"
         >:: test_swapped_record_order;
         "four-field vault record still evals Constr 0 [ben; cust; deadline; min]"
         >:: test_four_field_vault_record_eval;
         "R.missing on a declared record is a located unknown-field"
         >:: test_unknown_field_on_declared_record;
         "older Box record admits" >:: test_older_box_retired;
         "older Datum.owner without record stays precise"
         >:: test_older_no_record_owner_retired;
         "older Datum.beneficiary without record stays precise"
         >:: test_older_no_record_beneficiary_retired;
         "older vault record admits" >:: test_older_vault_retired;
         "older missing field stays precise" >:: test_older_missing_field_retired;
         "older swapped record admits" >:: test_older_swapped_record_retired ]

let () = run_test_tt_main suite
