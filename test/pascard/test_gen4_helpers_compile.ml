(* GEN-4 — non-recursive require-block procedures (FAM-1 retirement,
   lane 88 r9).

   [procedure Name] ... [end;] is unfolded at a main-block call on the
   public [Pascard.compile_source] path. Calls sit in the main block
   only: a call inside a routine body or inside a case arm is refused
   ([PASC-EP-E014]), as are unknown callees. GEN-3 three-arm Constr
   dispatch stays enrolled.

   The older-route [function]/[call] spellings admit on the live older
   route (retirement disarmed) and keep the locked verdicts; the
   no-cast MintsExactlyOne mix keeps a precise E022 fail-close
   (pinned by the [test_older_*] cells). *)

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
   credential the helper tests pin). *)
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

(* Lane 88 r13 (ADDENDUM 8(1), audit): the helper gate carries the
   Spending cast at the entry. *)
let signed_by_helper_source =
  Printf.sprintf
    {|program Helper;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
procedure Check;
begin
  require(SignedBy(ctx.TxInfo, Owner));
end;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Check;
  accept
end.|}
    owner_hex

let signed_by_and_validity_helper_source =
  Printf.sprintf
    {|program HelperFloor;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Floor: PosixTime = 1000;
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
procedure Check;
begin
  require(SignedBy(ctx.TxInfo, Owner));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, Floor));
end;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Check;
  accept
end.|}
    owner_hex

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

(* Locked self-call: refused — routine bodies contain no calls. *)
let recursive_helper_source =
  Printf.sprintf
    {|program RecursiveHelper;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
procedure Check;
begin
  require(SignedBy(ctx.TxInfo, Owner));
  Check;
end;
begin
  Check;
  accept
end.|}
    owner_hex

let unknown_call_source =
  {|program MissingHelper;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  Missing;
  accept
end.|}

(* Locked call inside a case arm: refused — calls sit in the main
   block, not in branch position. *)
let unsupported_helper_source =
  Printf.sprintf
    {|program UnsupportedHelper;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
procedure Check;
begin
  require(SignedBy(ctx.TxInfo, Owner));
  require(MintsExactlyOne(ctx.TxInfo));
end;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0:
      Check;
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, Owner));
      accept;
  end;
end.|}
    owner_hex

(* Older-route spellings (retired). *)
let retired_signed_by_helper_source =
  Printf.sprintf
    {|program Helper;
params Context
const Owner: PaymentKeyHash = "%s";
function Check
begin
  require Context.Tx.SignedBy(Owner);
  accept
end-function
begin
  call Check
end.|}
    owner_hex

let retired_signed_by_and_validity_helper_source =
  Printf.sprintf
    {|program HelperFloor;
params Context
const Floor: Integer = 1000;
const Owner: PaymentKeyHash = "%s";
function Check
begin
  require Context.Tx.SignedBy(Owner);
  require Context.Validity.StartsAtOrAfter(Floor);
  accept
end-function
begin
  call Check
end.|}
    owner_hex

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

let retired_recursive_helper_source =
  Printf.sprintf
    {|program RecursiveHelper;
params Context
const Owner: PaymentKeyHash = "%s";
function Check
begin
  require Context.Tx.SignedBy(Owner);
  call Check
  accept
end-function
begin
  call Check
end.|}
    owner_hex

let retired_unknown_call_source =
  {|program MissingHelper;
params Context
begin
  call Missing
end.|}

let retired_unsupported_helper_source =
  Printf.sprintf
    {|program UnsupportedHelper;
params Context
const Owner: PaymentKeyHash = "%s";
type Action = (Go, Stop);
function Check
begin
  require Context.Tx.SignedBy(Owner);
  require Context.Tx.MintsExactlyOne();
  accept
end-function
begin
  case Context.Redeemer of
  Go: begin
    call Check
  end;
  Stop: begin
    require Context.Tx.SignedBy(Owner);
    accept
  end
  end
end.|}
    owner_hex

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
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start
  | None -> assert_failure (label ^ ": no primary location"))

let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let spending_data ?(signatories = []) ?(validity_lower = 0)
    ?(outputs = [ (pkh_ben, 40) ]) () =
  Fx.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
    (Fx.Spending
       { tx_id = "gen4-helpers-compile"; out_index = 0; redeemer_int = 0;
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

(* − procedure SignedBy inlined via main-block call; stated key accepts. *)
let test_signed_by_helper_inlines_and_eval _ =
  let compiled = compile_ok "SignedBy procedure via call" signed_by_helper_source in
  assert_equal ~msg:"SignedBy procedure residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "SignedBy procedure produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner signer" (data ~signatories:[ owner_pkh ]);
  reject compiled "wrong signer" (data ~signatories:[ pkh_ben ]);
  reject compiled "missing signer" (data ~signatories:[])

(* + procedure with SignedBy + StartsAtOrAfter(PosixTime const) inlined. *)
let test_signed_by_and_validity_helper_inlines _ =
  let compiled =
    compile_ok "SignedBy+validity procedure via call"
      signed_by_and_validity_helper_source
  in
  assert_equal ~msg:"SignedBy+validity procedure residual mode" (Some Arts.Residual)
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

(* + GEN-3 Go/Stop/Wait still compiles as locked dispatch. *)
let test_go_stop_wait_without_functions_still_compiles _ =
  let compiled =
    compile_ok "Go/Stop/Wait SignedBy+accept" go_stop_wait_source
  in
  assert_equal ~msg:"Go/Stop/Wait residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "Go/Stop/Wait produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  accept compiled "Go + ben"
    (ctx ~redeemer:go_redeemer ~signatories:[ pkh_ben ]);
  reject compiled "Go + cust"
    (ctx ~redeemer:go_redeemer ~signatories:[ pkh_cust ]);
  accept compiled "Stop + cust"
    (ctx ~redeemer:stop_redeemer ~signatories:[ pkh_cust ]);
  accept compiled "Wait + wait"
    (ctx ~redeemer:wait_redeemer ~signatories:[ pkh_wait ]);
  reject compiled "unknown Constr 3"
    (ctx ~redeemer:(data_constr 3 []) ~signatories:[ pkh_ben ])

(* − self-call inside the same routine fail-closes (PASC-EP-E014). *)
let test_recursive_call_fail_closes _ =
  assert_fail_closed ~label:"recursive call Check inside procedure Check"
    ~must_codes:[ "PASC-EP-E014" ] recursive_helper_source

(* − unknown call fail-closes (PASC-EP-E014). *)
let test_unknown_call_fail_closes _ =
  assert_fail_closed ~label:"call Missing"
    ~must_codes:[ "PASC-EP-E014" ] unknown_call_source

(* − call inside a case arm fail-closes (PASC-EP-E014: calls sit in the
   main block, not in branch position). *)
let test_unsupported_helper_require_fail_closes _ =
  assert_fail_closed ~label:"call in case arm"
    ~must_codes:[ "PASC-EP-E014" ] unsupported_helper_source

(* Retirement disarmed: the older-route [function]/[call] spellings admit
   on the live older route and keep the verdicts of the locked cells. *)
let test_older_signed_by_helper_retired _ =
  let compiled =
    compile_ok "older SignedBy helper" retired_signed_by_helper_source
  in
  assert_equal ~msg:"older SignedBy helper residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "older Owner signer" (data ~signatories:[ owner_pkh ]);
  reject compiled "older wrong signer" (data ~signatories:[ pkh_ben ]);
  reject compiled "older missing signer" (data ~signatories:[])

let test_older_signed_by_validity_helper_retired _ =
  let compiled =
    compile_ok "older SignedBy+validity helper"
      retired_signed_by_and_validity_helper_source
  in
  assert_equal ~msg:"older SignedBy+validity helper residual mode"
    (Some Arts.Residual) compiled.Arts.residual_mode;
  let data ~signatories ~validity_lower =
    spending_data ~signatories ~validity_lower ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "older Owner + validity_lower = 1000"
    (data ~signatories:[ owner_pkh ] ~validity_lower:1000);
  reject compiled "older Owner + validity_lower = 999"
    (data ~signatories:[ owner_pkh ] ~validity_lower:999);
  reject compiled "older wrong signer at time 1000"
    (data ~signatories:[ pkh_ben ] ~validity_lower:1000)

let test_older_go_stop_wait_retired _ =
  let compiled =
    compile_ok "older Go/Stop/Wait" retired_go_stop_wait_source
  in
  assert_equal ~msg:"older Go/Stop/Wait residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "older Go + ben"
    (ctx ~redeemer:go_redeemer ~signatories:[ pkh_ben ]);
  reject compiled "older Go + cust"
    (ctx ~redeemer:go_redeemer ~signatories:[ pkh_cust ]);
  accept compiled "older Stop + cust"
    (ctx ~redeemer:stop_redeemer ~signatories:[ pkh_cust ]);
  accept compiled "older Wait + wait"
    (ctx ~redeemer:wait_redeemer ~signatories:[ pkh_wait ])

let test_older_recursive_retired _ =
  (* r10 item 4: parses nowhere (unrestricted recursion) → E2405. *)
  assert_precise ~label:"older recursive helper" ~code:"PASC-E2405" ~line:7
    ~col:8 retired_recursive_helper_source

let test_older_unknown_call_retired _ =
  (* r10 item 4: parses nowhere (unknown function) → precise E024. *)
  assert_precise ~label:"older unknown call" ~code:"PASC-P5-E024" ~line:4
    ~col:3 retired_unknown_call_source

let test_older_unsupported_helper_retired _ =
  (* r10: the no-cast MintsExactlyOne leg has no teaching lowerer, so
     the older spelling fail-closes E022 (ADDENDUM 6(3): purpose-specific
     leg, no minting cast); the call-in-arm never gets to lower. *)
  assert_fail_closed ~label:"older call in case arm"
    ~must_codes:[ "PASC-P5-E022" ] retired_unsupported_helper_source

let suite =
  "gen4-helpers-compile"
  >::: [ "SignedBy procedure inlines via call; stated key accepts"
         >:: test_signed_by_helper_inlines_and_eval;
         "SignedBy+StartsAtOrAfter procedure inlines PosixTime const"
         >:: test_signed_by_and_validity_helper_inlines;
         "GEN-3 Go/Stop/Wait dispatch stays enrolled"
         >:: test_go_stop_wait_without_functions_still_compiles;
         "recursive call inside the same routine fail-closes"
         >:: test_recursive_call_fail_closes;
         "unknown call Missing fail-closes"
         >:: test_unknown_call_fail_closes;
         "call inside a case arm fail-closes PASC-EP-E014"
         >:: test_unsupported_helper_require_fail_closes;
         "older SignedBy helper retired"
         >:: test_older_signed_by_helper_retired;
         "older SignedBy+validity helper retired"
         >:: test_older_signed_by_validity_helper_retired;
         "older Go/Stop/Wait retired" >:: test_older_go_stop_wait_retired;
         "older recursive helper retired" >:: test_older_recursive_retired;
         "older unknown call retired" >:: test_older_unknown_call_retired;
         "older unsupported helper retired"
         >:: test_older_unsupported_helper_retired ]

let () = run_test_tt_main suite
