(* EP-PASCARD M2 — three purpose forms and expressions.

   Characterization through the public entries ([Pascard.compile_source]
   and the shipped CLI), evaluated with
   [Cabol_backend.Eval_reference.evaluate_validator_with_data] on the
   six-purpose matrix from [Ep_test_context]. Covers: the named-purpose
   cast (minting), R1 accept-all, R2 TxInfo/const legs (all-six matrix)
   with Datum reads refused without the cast, integer/const operands,
   if/and/or/not/comparisons, subranges, in-file LD-P2 sections, the
   legacy purpose-line fix, and redeemer agnosticism. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Ctx = Ep_test_context
module U = Cabol_uplc.Uplc_ast
module Purpose = Cabol_kernel.Script_context

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_PUBLIC_CLI unset — run via the dune test stanza (injected \
         test path)"

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_temp_program src =
  let path = Filename.temp_file "ep_m2_prog" ".pascard" in
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc src);
  path

let run_cli args =
  let out_p = Filename.temp_file "ep_m2_out" ".txt" in
  let err_p = Filename.temp_file "ep_m2_err" ".txt" in
  let status =
    Sys.command
      (Printf.sprintf "%s %s >%s 2>%s" (Filename.quote cli_path) args
         (Filename.quote out_p) (Filename.quote err_p))
  in
  let stdout = read_text out_p and stderr = read_text err_p in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
  (status, stdout, stderr)

let errors_of out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let compile_artifact_or_fail ~label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let compile_artifact_o1_or_fail ~label src =
  let out =
    Cabol_pascard.Pascard.compile_source_with
      ~requested_optimization:Cabol_common.Optimization_level.O1 src
  in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let accept artifact label data =
  try Ctx.require_accept artifact label data
  with Ctx.Verdict_mismatch msg -> assert_failure msg

let reject artifact label data =
  try Ctx.require_reject artifact label data
  with Ctx.Verdict_mismatch msg -> assert_failure msg

let assert_cli_check_compile_0 ~label src =
  let path = write_temp_program src in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () ->
      let status, _, stderr = run_cli ("check " ^ Filename.quote path) in
      assert_equal ~msg:(label ^ ": check exit 0; " ^ stderr) 0 status;
      let out_p = Filename.temp_file "ep_m2_uplc" ".uplc" in
      Fun.protect
        ~finally:(fun () -> try Sys.remove out_p with _ -> ())
        (fun () ->
          let status, _, stderr =
            run_cli
              ("compile " ^ Filename.quote path ^ " -o "
             ^ Filename.quote out_p)
          in
          assert_equal ~msg:(label ^ ": compile exit 0; " ^ stderr) 0
            status))

(* ------------------------------------------------------------------ *)
(* Programs.                                                          *)
(* ------------------------------------------------------------------ *)

let named_minting_src =
  {|program MintingGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  MintScript: PlutusV3.MintingScript;
begin
  MintScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  accept
end.
|}

let r1_src =
  {|program AlwaysAccept;
plutus v3;
begin
  accept
end.
|}

let r2_datum_src =
  {|program ClaimWindow;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(SignedBy(ctx.TxInfo, ctx.ScriptInfo.Datum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ctx.ScriptInfo.Datum.deadline));
  accept
end.
|}

(* Lane 88 r13 (ADDENDUM 8(1), audit): the signer gate carries the
   Spending cast; no-cast SignedBy is a located refusal. *)
let r2_const_src =
  {|program CustodianGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Custodian: PaymentKeyHash =
    PaymentKeyHash('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, Custodian));
  accept
end.
|}

(* Lane 88 r13 (ADDENDUM 8(1), audit): the timelock carries the
   Spending cast; no-cast StartsAtOrAfter is a located refusal. *)
let r2_timelock_src =
  {|program TimeLockAnyPurpose;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1790000000));
  accept
end.
|}

let contains_substring sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  n = 0 || go 0

let custodian_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

(* 28 bytes decoded from [custodian_hex]. *)
let custodian_pkh =
  let hex_value c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> failwith "bad hex"
  in
  String.init 28 (fun i ->
      Char.chr
        ((hex_value custodian_hex.[2 * i] lsl 4)
        + hex_value custodian_hex.[(2 * i) + 1]))

let time_lock_src =
  {|program TimeLock;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  accept
end.
|}

(* Lane 88 r13 (ADDENDUM 8(1), audit): the branch carries the
   Spending cast for its SignedBy condition. *)
let if_accept_src =
  {|program CustodianBranch;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Custodian: PaymentKeyHash =
    PaymentKeyHash('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  if SignedBy(ctx.TxInfo, Custodian) then accept else reject
end.
|}

let bool_combo_src =
  {|program ComboGate;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary)
    and StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline)
    and ClaimDatum.deadline < 2000);
  accept
end.
|}

let in_file_types_src =
  {|program InFileVesting;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: PosixTime;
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
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
|}

(* Locked form: the Datum legs need the entry casts (WO M2, lane-rules
   R2); the subrange bound is enforced when the datum decodes. *)
let subrange_src =
  {|program AttemptGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  AttemptCount = 0 .. 100;
  Attempts = record
    tries: AttemptCount;
    deadline: PosixTime;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimAttempts: Attempts;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimAttempts :=
    SpendScript.Datum as Attempts;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimAttempts.deadline));
  require(ClaimAttempts.tries < 100);
  accept
end.
|}

(* ------------------------------------------------------------------ *)
(* CLI admission for the three forms.                                 *)
(* ------------------------------------------------------------------ *)

let test_m2_forms_check_compile_0 _test_ctxt =
  assert_cli_check_compile_0 ~label:"named minting" named_minting_src;
  assert_cli_check_compile_0 ~label:"R1" r1_src;
  assert_cli_check_compile_0 ~label:"R2 timelock" r2_timelock_src;
  assert_cli_check_compile_0 ~label:"R2 const" r2_const_src;
  assert_cli_check_compile_0 ~label:"time lock" time_lock_src;
  assert_cli_check_compile_0 ~label:"if accept" if_accept_src;
  assert_cli_check_compile_0 ~label:"bool combo" bool_combo_src;
  assert_cli_check_compile_0 ~label:"in-file types" in_file_types_src;
  assert_cli_check_compile_0 ~label:"subrange" subrange_src

(* ------------------------------------------------------------------ *)
(* Named purpose: minting only.                                       *)
(* ------------------------------------------------------------------ *)

let test_m2_named_minting_only _test_ctxt =
  let artifact = compile_artifact_or_fail ~label:"named minting" named_minting_src in
  accept artifact "minting accepts" (Ctx.context_of_purpose Purpose.Minting);
  List.iter
    (fun purpose ->
      match purpose with
      | Purpose.Minting -> ()
      | _ ->
          reject artifact
            ("purpose " ^ Ctx.purpose_name purpose)
            (Ctx.context_of_purpose purpose))
    Ctx.known_purposes;
  List.iter
    (fun (label, script_info) ->
      reject artifact ("malformed script info: " ^ label)
        (Ctx.with_script_info script_info))
    Ctx.malformed_script_infos

(* ------------------------------------------------------------------ *)
(* R1 accepts everything, including malformed contexts: scope (user   *)
(* decision 2026-11-11) exempts no-purpose scripts from ruling 18's    *)
(* ledger-context checks — R1 compiles to (lam ctx (con unit ())).     *)
(* ------------------------------------------------------------------ *)

let test_m2_r1_accepts_all _test_ctxt =
  let artifact = compile_artifact_or_fail ~label:"R1" r1_src in
  List.iter
    (fun purpose ->
      accept artifact
        ("purpose " ^ Ctx.purpose_name purpose)
        (Ctx.context_of_purpose purpose))
    Ctx.known_purposes;
  List.iter
    (fun (label, script_info) ->
      accept artifact ("malformed script info: " ^ label)
        (Ctx.with_script_info script_info))
    Ctx.malformed_script_infos;
  accept artifact "non-constr context" (Ctx.bstr "junk");
  accept artifact "datum Nothing" (Ctx.with_spending_datum Ctx.nothing (Ctx.spending_data ()))

(* ------------------------------------------------------------------ *)
(* R2 Datum reads need the cast (WO M2, lane-rules R2).              *)
(* ------------------------------------------------------------------ *)

let test_m2_r2_datum_needs_cast _test_ctxt =
  let out = Cabol_pascard.Pascard.compile_source r2_datum_src in
  (match out.Cabol_backend.Compile.artifacts with
  | Some _ -> assert_failure "an R2 Datum read without a cast must be refused"
  | None -> ());
  let errors = errors_of out in
  let codes = List.map (fun (d : Diag.t) -> d.Diag.code) errors in
  assert_equal ~msg:"datum-needs-cast code" [ "PASC-EP-E008" ] codes;
  let msg = String.concat "; " (List.map Diag.to_string errors) in
  assert_bool
    ("the refusal names the cast; got: " ^ msg)
    (contains_substring "needs the spending cast" msg);
  (* The accept case: the same legs with the entry casts compile. *)
  let _ = compile_artifact_or_fail ~label:"time lock" time_lock_src in
  (* The shipped CLI refuses it too. *)
  let path = write_temp_program r2_datum_src in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () ->
      let status, _, _ = run_cli ("check " ^ Filename.quote path) in
      assert_bool "CLI check exits nonzero" (status <> 0))

(* ------------------------------------------------------------------ *)
(* R2 any-purpose matrix (WO M2 check).                               *)
(* ------------------------------------------------------------------ *)

(* Lane 88 r13 (ADDENDUM 8(1), audit): the Spending-cast timelock
   gates ScriptInfo exactly like the older Spending-default route —
   only the Spending purpose accepts (the r12 R2 matrix accepted every
   purpose and is removed). *)
let test_m2_r2_any_purpose_matrix _test_ctxt =
  let artifact =
    compile_artifact_or_fail ~label:"R2 timelock" r2_timelock_src
  in
  let bound = 1_790_000_000 in
  let base = Ctx.spending_data ~validity_lower:bound () in
  List.iter
    (fun purpose ->
      let data =
        match purpose with
        | Purpose.Spending -> base
        | _ ->
            Ctx.with_script_info ~base
              (Ctx.script_info_of_purpose purpose)
      in
      (match purpose with
      | Purpose.Spending ->
          accept artifact ("purpose " ^ Ctx.purpose_name purpose) data
      | _ ->
          reject artifact ("purpose " ^ Ctx.purpose_name purpose) data))
    Ctx.known_purposes;
  let early = Ctx.spending_data ~validity_lower:(bound - 1) () in
  reject artifact "spending below bound" early;
  reject artifact "minting below bound"
    (Ctx.with_script_info ~base:early
       (Ctx.script_info_of_purpose Purpose.Minting));
  (* R2 SI kind (user decision 2026-11-12; ruling 18): a non-Constr
     ScriptInfo rejects on the accept-only R2 route, at default and -O1.
     The time bound passes here, so only the Constr-kind check can
     reject. *)
  let nonconstr_si =
    Ctx.with_script_info ~base (U.I Z.zero)
  in
  reject artifact "R2 timelock rejects a non-Constr ScriptInfo" nonconstr_si;
  let artifact_o1 =
    compile_artifact_o1_or_fail ~label:"R2 timelock o1" r2_timelock_src
  in
  reject artifact_o1 "R2 timelock o1 rejects a non-Constr ScriptInfo"
    nonconstr_si

(* ------------------------------------------------------------------ *)
(* R2 with an LD-P3 const: no datum legs, any purpose with a signer.  *)
(* ------------------------------------------------------------------ *)

let test_m2_r2_const_verdicts _test_ctxt =
  let artifact = compile_artifact_or_fail ~label:"R2 const" r2_const_src in
  let signed_spending =
    Ctx.Fx.to_script_context_data ~signatories:[ custodian_pkh ]
      ~validity_lower:Ctx.deadline
      (Ctx.spending_fixture ())
  in
  accept artifact "custodian signed (spending)" signed_spending;
  reject artifact "custodian absent"
    (Ctx.Fx.to_script_context_data ~signatories:[ Ctx.ben28 ]
       ~validity_lower:Ctx.deadline
       (Ctx.spending_fixture ()));
  (* Lane 88 r13 (ADDENDUM 8(1), audit): the Spending cast gates
     ScriptInfo — a custodian-signed minting context rejects exactly
     like the older Spending-default route (the r12 row accepted). *)
  let signed_minting =
    match Ctx.context_of_purpose Purpose.Minting with
    | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ]) ->
        let fields =
          List.mapi
            (fun i f ->
              if i = Cabol_common.Plutus_v3.TxInfo.signatories then
                U.DataList [ Ctx.bstr custodian_pkh ]
              else f)
            fields
        in
        U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    | _ -> assert_failure "minting context is not a ScriptContext"
  in
  reject artifact "custodian signed (minting)" signed_minting

(* ------------------------------------------------------------------ *)
(* Expressions: literal bound, if/else, boolean combinations.         *)
(* ------------------------------------------------------------------ *)

let test_m2_time_lock_literal _test_ctxt =
  let artifact = compile_artifact_or_fail ~label:"time lock" time_lock_src in
  accept artifact "signed at 1000"
    (Ctx.spending_data ~validity_lower:1000 ());
  accept artifact "signed after 1000"
    (Ctx.spending_data ~validity_lower:1500 ());
  reject artifact "signed before 1000"
    (Ctx.spending_data ~validity_lower:999 ());
  reject artifact "unsigned at 1000"
    (Ctx.spending_data ~signatories:[] ~validity_lower:1000 ())

let test_m2_if_accept_else_reject _test_ctxt =
  let artifact = compile_artifact_or_fail ~label:"if accept" if_accept_src in
  accept artifact "custodian signed"
    (Ctx.Fx.to_script_context_data ~signatories:[ custodian_pkh ]
       ~validity_lower:Ctx.deadline
       (Ctx.spending_fixture ()));
  reject artifact "custodian absent"
    (Ctx.Fx.to_script_context_data ~signatories:[ Ctx.ben28 ]
       ~validity_lower:Ctx.deadline
       (Ctx.spending_fixture ()))

let test_m2_bool_combo _test_ctxt =
  let artifact = compile_artifact_or_fail ~label:"bool combo" bool_combo_src in
  accept artifact "signed timely under 2000" (Ctx.spending_data ());
  reject artifact "unsigned"
    (Ctx.spending_data ~signatories:[] ());
  reject artifact "early"
    (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ());
  (* Deadline at 2000 fails the comparison leg (datum deadline 1000 in
     the base context passes; rebuild with a late deadline). *)
  let late =
    Ctx.Fx.to_script_context_data ~signatories:[ Ctx.ben28 ]
      ~validity_lower:2500
      (Ctx.spending_fixture ~deadline_ms:2500 ())
  in
  reject artifact "deadline above 2000" late

(* ------------------------------------------------------------------ *)
(* In-file LD-P2 type section + subranges.                            *)
(* ------------------------------------------------------------------ *)

let test_m2_in_file_types _test_ctxt =
  let artifact =
    compile_artifact_or_fail ~label:"in-file types" in_file_types_src
  in
  accept artifact "signed timely" (Ctx.spending_data ());
  reject artifact "unsigned" (Ctx.spending_data ~signatories:[] ());
  reject artifact "early"
    (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ());
  reject artifact "minting"
    (Ctx.context_of_purpose Purpose.Minting);
  let base = Ctx.spending_data () in
  reject artifact "malformed datum"
    (Ctx.with_spending_datum
       (Ctx.just (U.Constr (Z.zero, [ Ctx.int 1; Ctx.int 2; Ctx.int 3 ])))
       base)

let test_m2_subrange_runtime _test_ctxt =
  let artifact = compile_artifact_or_fail ~label:"subrange" subrange_src in
  (* Attempts datum: Constr 0 [I tries; I deadline]. *)
  let with_attempts tries deadline_ms data =
    Ctx.with_spending_datum
      (Ctx.just (U.Constr (Z.zero, [ Ctx.int tries; Ctx.int deadline_ms ])))
      data
  in
  let base = Ctx.spending_data ~validity_lower:1000 () in
  accept artifact "tries in range, timely"
    (with_attempts 50 1000 base);
  reject artifact "tries above range"
    (with_attempts 101 1000 base);
  reject artifact "tries below range"
    (with_attempts (-1) 1000 base);
  reject artifact "validity early"
    (Ctx.spending_data ~validity_lower:500 ()
     |> with_attempts 50 1000)

(* ------------------------------------------------------------------ *)
(* Locked purpose gating: the checked cast is the gate. A SpendingScript
   cast accepts only Spending ScriptInfo; a MintingScript cast accepts
   only Minting; a program with no cast accepts every purpose. *)
(* ------------------------------------------------------------------ *)

let locked_spending_src =
  {|program LockedSpendingGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  accept
end.
|}

let locked_minting_src =
  {|program LockedMintingGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  Mint: PlutusV3.MintingScript;

begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;

  accept
end.
|}

let locked_ungated_src =
  {|program LockedUngated;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

begin
  accept
end.
|}

let test_m2_locked_written_purpose_gated _test_ctxt =
  assert_cli_check_compile_0 ~label:"locked spending" locked_spending_src;
  assert_cli_check_compile_0 ~label:"locked minting" locked_minting_src;
  let gated_only =
    compile_artifact_or_fail ~label:"locked spending" locked_spending_src
  in
  accept gated_only "spending accepts"
    (Ctx.context_of_purpose Purpose.Spending);
  List.iter
    (fun purpose ->
      match purpose with
      | Purpose.Spending -> ()
      | _ ->
          reject gated_only
            ("purpose " ^ Ctx.purpose_name purpose)
            (Ctx.context_of_purpose purpose))
    Ctx.known_purposes;
  List.iter
    (fun (label, script_info) ->
      reject gated_only ("malformed script info: " ^ label)
        (Ctx.with_script_info script_info))
    Ctx.malformed_script_infos;
  let gated_mint =
    compile_artifact_or_fail ~label:"locked minting" locked_minting_src
  in
  accept gated_mint "minting accepts"
    (Ctx.context_of_purpose Purpose.Minting);
  reject gated_mint "spending rejected"
    (Ctx.context_of_purpose Purpose.Spending);
  (* No cast, no gate: every purpose accepts. *)
  let ungated =
    compile_artifact_or_fail ~label:"locked ungated" locked_ungated_src
  in
  List.iter
    (fun purpose ->
      accept ungated
        ("purpose " ^ Ctx.purpose_name purpose)
        (Ctx.context_of_purpose purpose))
    Ctx.known_purposes

(* ------------------------------------------------------------------ *)
(* Redeemer agnosticism (any Data).                                   *)
(* ------------------------------------------------------------------ *)

let test_m2_redeemer_any_data _test_ctxt =
  let artifact =
    compile_artifact_or_fail ~label:"time lock" time_lock_src
  in
  let base = Ctx.spending_data () in
  let with_redeemer r =
    match base with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; r; script_info ])
    | _ -> assert_failure "base is not a ScriptContext"
  in
  List.iter
    (fun (label, r) -> accept artifact label (with_redeemer r))
    [
      ("int redeemer", Ctx.int 0);
      ("bytes redeemer", Ctx.bstr "spend");
      ("constr redeemer", U.Constr (Z.of_int 7, [ Ctx.int 1 ]));
      ("list redeemer", U.DataList [ Ctx.int 1; Ctx.int 2 ]);
      ("map redeemer", U.Map [ (Ctx.int 1, Ctx.int 2) ]);
    ]

(* Lane 48r2 S3 follow-up: the locked gate checks the table scalar
   kind of opaque declared fields. The certifying/proposing index is
   declared Data in the PlutusV3 unit, so a bytes index accepted
   (the r2 family matrix hole); the table fixes it to Integer. *)
let cert_gate_src =
  {|program CertIndexGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Si: PlutusV3.CertifyingScript;
begin
  Si :=
    ctx.ScriptInfo as PlutusV3.CertifyingScript;
  accept
end.
|}

let prop_gate_src =
  {|program PropIndexGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Si: PlutusV3.ProposingScript;
begin
  Si :=
    ctx.ScriptInfo as PlutusV3.ProposingScript;
  accept
end.
|}

let full_proposal_procedure =
  U.Constr
    (Z.zero,
      [ Ctx.int 0;
        Ctx.pubkey_credential "proposal-cred";
        U.Constr (Z.of_int 6, []) ])

let proposing_script_info_full () =
  let tag, _arity = Ctx.script_info_shape Purpose.Proposing in
  U.Constr (Z.of_int tag, [ Ctx.int 0; full_proposal_procedure ])

let require_error_term artifact label data =
  match Ctx.eval_outcome artifact data with
  | `Reject "error term" -> ()
  | `Reject message ->
      assert_failure
        (label ^ " must end in the error term, got fault: " ^ message)
  | `Accept -> assert_failure (label ^ " unexpectedly accepted")
  | `Non_unit -> assert_failure (label ^ " returned non-unit success")
  | `Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)

(** D2 reject-kind rule (2026-11-05): at the default level the index kind
    probe is dropped and the guarded unIData faults; at -O1 the named
    check stays. Arity mismatches keep the named error at both levels. *)
let require_fault ~fault artifact label data =
  match Ctx.eval_outcome artifact data with
  | `Reject message when message = fault -> ()
  | `Reject message ->
      assert_failure
        (label ^ " must end in fault " ^ fault ^ ", got: " ^ message)
  | `Accept -> assert_failure (label ^ " unexpectedly accepted")
  | `Non_unit -> assert_failure (label ^ " returned non-unit success")
  | `Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)

let test_m2_governance_index_kind _test_ctxt =
  let cert_artifact =
    compile_artifact_or_fail ~label:"certifying index gate" cert_gate_src
  in
  let prop_artifact =
    compile_artifact_or_fail ~label:"proposing index gate" prop_gate_src
  in
  let cert_artifact_o1 =
    compile_artifact_o1_or_fail ~label:"certifying index gate o1" cert_gate_src
  in
  let prop_artifact_o1 =
    compile_artifact_o1_or_fail ~label:"proposing index gate o1" prop_gate_src
  in
  let cert_tag, _ = Ctx.script_info_shape Purpose.Certifying in
  let prop_tag, _ = Ctx.script_info_shape Purpose.Proposing in
  let bytes28 = Ctx.bstr (String.make 28 'x') in
  let fault = "unIData: expected I Data" in
  accept cert_artifact "well-formed certifying accepts"
    (Ctx.with_script_info (Ctx.script_info_of_purpose Purpose.Certifying));
  accept prop_artifact "well-formed proposing accepts"
    (Ctx.with_script_info (proposing_script_info_full ()));
  accept cert_artifact_o1 "well-formed certifying accepts at o1"
    (Ctx.with_script_info (Ctx.script_info_of_purpose Purpose.Certifying));
  accept prop_artifact_o1 "well-formed proposing accepts at o1"
    (Ctx.with_script_info (proposing_script_info_full ()));
  require_fault ~fault cert_artifact "bytes certifying index faults"
    (Ctx.with_script_info
       (U.Constr (Z.of_int cert_tag, [ bytes28; Ctx.dummy_tx_cert ])));
  require_error_term cert_artifact_o1 "bytes certifying index is named at o1"
    (Ctx.with_script_info
       (U.Constr (Z.of_int cert_tag, [ bytes28; Ctx.dummy_tx_cert ])));
  require_fault ~fault prop_artifact "bytes proposing index faults"
    (Ctx.with_script_info
       (U.Constr (Z.of_int prop_tag, [ bytes28; full_proposal_procedure ])));
  require_error_term prop_artifact_o1 "bytes proposing index is named at o1"
    (Ctx.with_script_info
       (U.Constr (Z.of_int prop_tag, [ bytes28; full_proposal_procedure ])));
  require_error_term cert_artifact "zero-field certifying is the error term"
    (Ctx.with_script_info (U.Constr (Z.of_int cert_tag, [])));
  require_error_term cert_artifact_o1
    "zero-field certifying is the error term at o1"
    (Ctx.with_script_info (U.Constr (Z.of_int cert_tag, [])));
  require_error_term prop_artifact "zero-field proposing is the error term"
    (Ctx.with_script_info (U.Constr (Z.of_int prop_tag, [])));
  require_error_term prop_artifact_o1
    "zero-field proposing is the error term at o1"
    (Ctx.with_script_info (U.Constr (Z.of_int prop_tag, [])))

let () =
  run_test_tt_main
    ("ep-locked-m2"
    >::: [
           "forms check+compile 0" >:: test_m2_forms_check_compile_0;
           "governance index kind" >:: test_m2_governance_index_kind;
           "named minting only" >:: test_m2_named_minting_only;
           "R1 accepts all" >:: test_m2_r1_accepts_all;
           "R2 datum needs cast" >:: test_m2_r2_datum_needs_cast;
           "R2 any-purpose matrix" >:: test_m2_r2_any_purpose_matrix;
           "R2 const verdicts" >:: test_m2_r2_const_verdicts;
           "time lock literal" >:: test_m2_time_lock_literal;
           "if accept else reject" >:: test_m2_if_accept_else_reject;
           "bool combo" >:: test_m2_bool_combo;
           "in-file types" >:: test_m2_in_file_types;
           "subrange runtime" >:: test_m2_subrange_runtime;
           "locked checked-cast purpose gated"
           >:: test_m2_locked_written_purpose_gated;
           "redeemer any data" >:: test_m2_redeemer_any_data;
         ])
