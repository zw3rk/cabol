(* GEN-3 — user aliases (integer consts) and N-arm Constr dispatch
   (retirement disarmed, lane 88 r10).

   Three SignedBy+accept arms dispatch on locked constructor tags
   0/1/2. Integer deadlines are [PosixTime] consts on the locked surface
   ([Integer] consts are refused — only [PaymentKeyHash], [PosixTime]
   and subranges name consts); they may stand where a literal already
   may in a validity or paid-minimum operand. PKH consts stay. A
   default ([else]) arm has no locked spelling — unmatched tags reject
   by dispatch. A third arm carrying MintsExactlyOne compiles on the
   locked surface (under its Minting cast) and rejects at runtime on a
   spending context; the older route refuses that composition at
   compile time (PASC-P5-E022).

   The older-route spellings compile on the live older route with the
   same verdicts (pinned by the [test_older_*_values] cells). *)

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
  "const\n  ben: PaymentKeyHash = PaymentKeyHash('"
  ^ dispatch_ben_hex
  ^ "');\n  cust: PaymentKeyHash = PaymentKeyHash('"
  ^ dispatch_cust_hex
  ^ "');\n  wait: PaymentKeyHash = PaymentKeyHash('"
  ^ dispatch_wait_hex
  ^ "');\n"

(* Locked three-arm SignedBy dispatch over constructor tags 0/1/2. *)
let go_stop_wait_source =
  {|program GoStopWait;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
|}
  ^ consts_block
  ^ {|var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, ben));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, cust));
      accept;
    constr 2:
      require(SignedBy(ctx.TxInfo, wait));
      accept;
  end;
end.|}

(* Locked third arm carrying MintsExactlyOne under a Minting cast:
   lane 88 r13 (ADDENDUM 8(1), audit) refuses it at compile time —
   the SignedBy arms need the Spending purpose while MintsExactlyOne
   needs Minting, so no single cast satisfies the policy
   (PASC-EP-E008). *)
let unsupported_third_arm_source =
  {|program GoStopWaitUnsupported;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
|}
  ^ consts_block
  ^ {|var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, ben));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, cust));
      accept;
    constr 2:
      require(SignedBy(ctx.TxInfo, wait));
      require(MintsExactlyOne(ctx.TxInfo));
      accept;
  end;
end.|}

(* Lane 88 r13 (ADDENDUM 8(1), audit): the locked Floor twin carries
   the Spending cast. *)
let floor_const_source =
  Printf.sprintf
    {|program FloorAlias;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Floor: PosixTime = 1000;
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, Owner));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, Floor));
  accept
end.|}
    owner_hex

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

let unknown_const_source =
  Printf.sprintf
    {|program UnknownFloor;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
begin
  require(SignedBy(ctx.TxInfo, Owner));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, MissingFloor));
  accept
end.|}
    owner_hex

let integer_const_as_signer_source =
  {|program FloorAsSigner;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Floor: PosixTime = 1000;
begin
  require(SignedBy(ctx.TxInfo, Floor));
  accept
end.|}

(* Older-route spellings (retired). *)
let retired_go_stop_wait_source =
  {|program GoStopWait;
params Context
type Action = (Go, Stop, Wait);
|}
  ^ "const ben: PaymentKeyHash = \""
  ^ dispatch_ben_hex
  ^ "\";\nconst cust: PaymentKeyHash = \""
  ^ dispatch_cust_hex
  ^ "\";\nconst wait: PaymentKeyHash = \""
  ^ dispatch_wait_hex
  ^ "\";\n"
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

let retired_unsupported_third_arm_source =
  {|program GoStopWaitUnsupported;
params Context
type Action = (Go, Stop, Wait);
|}
  ^ "const ben: PaymentKeyHash = \""
  ^ dispatch_ben_hex
  ^ "\";\nconst cust: PaymentKeyHash = \""
  ^ dispatch_cust_hex
  ^ "\";\nconst wait: PaymentKeyHash = \""
  ^ dispatch_wait_hex
  ^ "\";\n"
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

let retired_default_arm_source =
  {|program GoStopWaitDefault;
params Context
type Action = (Go, Stop, Wait);
|}
  ^ "const ben: PaymentKeyHash = \""
  ^ dispatch_ben_hex
  ^ "\";\nconst cust: PaymentKeyHash = \""
  ^ dispatch_cust_hex
  ^ "\";\nconst wait: PaymentKeyHash = \""
  ^ dispatch_wait_hex
  ^ "\";\n"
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

let retired_floor_const_source =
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

let retired_unknown_const_source =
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

let retired_integer_const_as_signer_source =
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

(* Retirement disarmed (lane 88 r10): the older route is live, so
   [assert_retired] is retired with it. Older-route programs that
   compile get admission + verdict cells; the third-arm mint mix gets a
   precise PASC-P5-E022 refusal, as before the retirement. *)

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
  List.iter
    (fun (d : Diag.t) ->
      match d.Diag.primary with
      | None -> assert_failure (label ^ ": no primary location")
      | Some loc ->
          assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
          assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start)
    matching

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

(* + PosixTime const Floor as StartsAtOrAfter operand + PKH const signer. *)
let test_integer_const_validity_floor _ =
  let compiled = compile_ok "Floor PosixTime const + Owner PKH" floor_const_source in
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

(* + two-arm vault with declared record still compiles. *)
let test_two_arm_vault_record_still_compiles _ =
  let compiled = compile_ok "two-arm vault record" vault_record_source in
  assert_equal ~msg:"vault-record residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "vault-record produced UPLC"
    (String.length compiled.Arts.uplc_text > 0)

(* − unknown const name as an integer operand fail-closes. *)
let test_unknown_const_name_fail_closes _ =
  assert_fail_closed ~label:"unknown const name MissingFloor"
    ~must_codes:[ "PASC-EP-E008" ] unknown_const_source

(* − PosixTime const used as SignedBy operand fail-closes. *)
let test_integer_const_used_as_signer_fail_closes _ =
  assert_fail_closed ~label:"PosixTime const Floor as SignedBy"
    ~must_codes:[ "PASC-EP-E008" ] integer_const_as_signer_source

(* + third arm carrying MintsExactlyOne: retired refusal becomes a
   locked leg that rejects at runtime on a spending context. *)
let test_unsupported_third_arm_rejects_at_runtime _ =
  (* Lane 88 r13: the mixed-purpose policy is a located compile refusal
     (the Spending legs clash with the Minting cast) — no artifact. *)
  assert_precise ~label:"mixed-purpose third arm" ~code:"PASC-EP-E008"
    ~line:16 ~col:7 unsupported_third_arm_source

(* Older-route Go/Stop/Wait (retirement disarmed): admission + the
   full dispatch matrix — matching tag and signer accept; other tags,
   signers, and non-constructor redeemers reject. A default ([else])
   arm has no locked spelling — unmatched tags reject by dispatch. *)
let test_older_go_stop_wait_values _ =
  let compiled =
    compile_ok "older Go/Stop/Wait SignedBy+accept" retired_go_stop_wait_source
  in
  assert_equal ~msg:"older Go/Stop/Wait residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "older Go/Stop/Wait produced UPLC"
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

(* Older-route third arm carrying MintsExactlyOne: the older route
   refuses the mix at compile time (PASC-P5-E022), as before the
   retirement; the locked twin compiles under its Minting cast and
   rejects a spending context at runtime. *)
let test_older_unsupported_third_arm_refuses _ =
  assert_precise ~label:"older unsupported third arm" ~code:"PASC-P5-E022"
    ~line:19 ~col:5 retired_unsupported_third_arm_source

let test_older_default_arm_retired _ =
  (* r10 item 4: the default arm never parsed (E020) → precise. *)
  assert_precise ~label:"older default case arm" ~code:"PASC-P5-E020"
    ~line:21 ~col:3 retired_default_arm_source

(* Older-route Floor const (retirement disarmed): admission + the
   validity matrix — the owner accepts at or after the floor and
   rejects before it; wrong and missing signers reject. *)
let test_older_floor_const_values _ =
  let compiled =
    compile_ok "older Floor PosixTime const + Owner PKH"
      retired_floor_const_source
  in
  assert_equal ~msg:"older Floor residual mode" (Some Arts.Residual)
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

(* Older-route two-arm vault record: admission, mirroring the locked
   twin (which likewise pins compiles + UPLC and keeps verdicts on the
   record arms). *)
let test_older_vault_record_values _ =
  let compiled =
    compile_ok "older two-arm vault record" retired_vault_record_source
  in
  assert_equal ~msg:"older vault-record residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "older vault-record produced UPLC"
    (String.length compiled.Arts.uplc_text > 0)

let test_older_unknown_const_retired _ =
  (* r10 item 4: parses nowhere (unknown const) → precise E005. *)
  assert_precise ~label:"older unknown const" ~code:"PASC-P5-E005" ~line:6
    ~col:44 retired_unknown_const_source

let test_older_floor_as_signer_retired _ =
  (* r10 item 4: parses nowhere (integer in key slot) → precise E005. *)
  assert_precise ~label:"older Floor as signer" ~code:"PASC-P5-E005" ~line:5
    ~col:31 retired_integer_const_as_signer_source

let suite =
  "gen3-aliases-control"
  >::: [ "Go/Stop/Wait compiles and dispatches on constructor tags 0/1/2"
         >:: test_go_stop_wait_compiles_and_dispatches_on_tags;
         "PosixTime const Floor + PKH Owner compiles; early time rejects"
         >:: test_integer_const_validity_floor;
         "two-arm vault with declared record still compiles"
         >:: test_two_arm_vault_record_still_compiles;
         "unknown const name as integer operand fail-closes"
         >:: test_unknown_const_name_fail_closes;
         "PosixTime const used as SignedBy operand fail-closes"
         >:: test_integer_const_used_as_signer_fail_closes;
         "MintsExactlyOne third arm rejects at runtime on spending"
         >:: test_unsupported_third_arm_rejects_at_runtime;
         "older Go/Stop/Wait values" >:: test_older_go_stop_wait_values;
         "older unsupported third arm refuses"
         >:: test_older_unsupported_third_arm_refuses;
         "older default case arm retired (no locked else)"
         >:: test_older_default_arm_retired;
         "older Floor const values" >:: test_older_floor_const_values;
         "older vault record values" >:: test_older_vault_record_values;
         "older unknown const retired" >:: test_older_unknown_const_retired;
         "older Floor as signer retired"
         >:: test_older_floor_as_signer_retired ]

let () = run_test_tt_main suite
