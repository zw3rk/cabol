(* QR (gap-closure 2026-10-03) — route landing: the locked FC01 surface.

   The locked fixture test/family/locked_fc01/family_vesting_claim.pascard
   (bytes frozen by campaign law) must parse exit 0 on the base parse route
   (WO QR-pascard success criterion). Each locked form is exercised by a
   minimal program of this lane's own writing:

   - the locked header trio: 'uses <Module>, …;', 'plutus v3;' (trailing
     semicolon), 'params ctx: <Module>.ScriptContext;' (dotted typed
     context, trailing semicolon);
   - the typed var section, [var] alone on its line, one binding per line;
   - the downcast assignments 'x := y.Sel as Mod.Type;' broken after ':=';
   - the parenthesized two-operand requires
     'require(SignedBy(ctx.TxInfo, d.f));' and
     'require(StartsAtOrAfter(ctx.TxInfo.Validity, d.f));'.

   Value level: with the datum record declared in-file, the locked program
   compiles to the residual signer+validity plan and is evaluated against
   concrete script contexts — datum beneficiary signer present and validity
   at/after the datum deadline accepts; a wrong signer and an early
   validity lower bound reject fail-closed. The exact fixture (record
   imported through [uses]) compiles on the EP locked compiler with
   checked casts (M1); its verdicts are covered in test_ep_locked_m1.

   Located diagnostics (exact line:col): a non-uses IDENT-led header, a
   locked params line whose type is not a ScriptContext, a require whose
   context operand is not ctx.TxInfo, and an assignment whose [as] type
   contradicts the declared var type. Pre-lock regression: every
   FC00–FC07 route-register example still parses exit 0 and FC01-claim
   still compiles to a residual artifact. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Fx = Cabol_kernel.Sc_fixture
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

(* ------------------------------------------------------------------ *)
(* Harness                                                             *)
(* ------------------------------------------------------------------ *)

(** Injected by the dune stanza — absence is a hard failure. *)
let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_PUBLIC_CLI unset — run via the dune test stanza (injected \
         test path)"

(** Under [dune test] the working directory is not the workspace root; the
   stanza injects PASCARD_WORKSPACE_ROOT so the byte-frozen fixture, the
   route-register examples, and FC01-claim resolve from the source tree.
   Direct runs (unset) fall back to the current directory. *)
let workspace_root =
  match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
  | Some r when r <> "" -> r
  | _ -> Sys.getcwd ()

let repo_path rel = Filename.concat workspace_root rel

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let with_temp_source ~prefix source f =
  let path = Filename.temp_file prefix ".pascard" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () -> f path)

(** Run [<cli> parse FILE]; capture (status, stdout, stderr). *)
let cli_parse path =
  let out_p = Filename.temp_file "qr_parse_out" ".txt" in
  let err_p = Filename.temp_file "qr_parse_err" ".txt" in
  let status =
    Sys.command
      (Printf.sprintf "%s parse %s >%s 2>%s" (Filename.quote cli_path)
         (Filename.quote path) (Filename.quote out_p) (Filename.quote err_p))
  in
  let stdout = read_text out_p and stderr = read_text err_p in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
  (status, stdout, stderr)

let assert_parses_exit_0 ~label src =
  with_temp_source ~prefix:"qr_locked" src (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_equal ~msg:(label ^ ": exit") 0 status;
      assert_bool
        (label ^ ": no stderr diagnostics: " ^ String.escaped stderr)
        (String.trim stderr = "");
      stdout)

let errors_of out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

(** Assert the compile outcome's first error carries [code] at
    [file:line:col] (1-based, the diagnostic's primary location). *)
let assert_located_error ~label ~line ~col ~code src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match errors_of out with
  | d :: _ ->
      let loc =
        match d.Diag.primary with
        | Some loc -> loc
        | None -> assert_failure (label ^ ": no primary location")
      in
      assert_equal ~msg:(label ^ ": code") code d.Diag.code;
      assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start
  | [] ->
      assert_failure
        (label ^ ": expected an error diagnostic, got none (artifacts: "
       ^ string_of_bool
           (match out.Cabol_backend.Compile.artifacts with Some _ -> true | None -> false)
       ^ ")")

let compile_artifact_or_fail ~label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let eval_accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let eval_reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)

(* ------------------------------------------------------------------ *)
(* The locked fixture (read-only, byte-frozen by campaign law)          *)
(* ------------------------------------------------------------------ *)

let locked_fixture_rel = "test/family/locked_fc01/family_vesting_claim.pascard"
let locked_fixture_path = repo_path locked_fixture_rel

(* ------------------------------------------------------------------ *)
(* Minimal locked-form programs (this lane's own writing)              *)
(* ------------------------------------------------------------------ *)

(* The locked header trio over a minimal body: uses clause, era clause with
   its trailing semicolon, dotted typed context with its trailing
   semicolon. No var/assignment/require forms — the header shell alone. *)
let locked_header_shell =
  {|program LockedHeaderShell;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}

(* Header trio + typed var section ([var] alone on its line) + both
   downcast assignments, each broken after [:=] exactly as the fixture
   spells them. *)
let locked_vars_and_assignments =
  {|program LockedVarsAndAssignments;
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
  accept
end.
|}

(* The full locked body with the datum record declared in-file: both
   parenthesized two-operand requires resolve their field indexes against
   the declared record and compile to the residual signer+validity plan.
   Field spellings follow the Menhir route's builtin lattice
   (PubKeyHash/Integer, FC07-style). *)
let locked_declared_record =
  {|program LockedDeclared;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type VestingDatum record beneficiary:PubKeyHash deadline:Integer
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
|}

(* Diagnostic spot-check sources. Positioned by line:col below. *)
let spot_unknown_header =
  {|program SpotUnknownHeader;
frobnicate A, B;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}

let spot_params_not_scriptcontext =
  {|program SpotParamsNotCtx;
plutus v3;
params ctx: VestingDatumV1.VestingDatum;
begin
  accept
end.
|}

let spot_bad_context_operand =
  {|program SpotBadOperand;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type VestingDatum record beneficiary:PubKeyHash deadline:Integer
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  require(SignedBy(ctx.SidInfo, ClaimDatum.beneficiary));
  accept
end.
|}

let spot_as_type_mismatch =
  {|program SpotAsMismatch;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.WrongScript;
  accept
end.
|}

(* ------------------------------------------------------------------ *)
(* Route-register regression set (FC00–FC07, the 12 port/claim/…)      *)
(* ------------------------------------------------------------------ *)

let route_register_examples =
  List.map repo_path
    [
      "examples/family/contracts/FC00-always-accept/pascard/port.pascard";
    "examples/family/contracts/FC01-vesting/pascard/port.pascard";
    "examples/family/contracts/FC01-vesting/pascard/claim.pascard";
    "examples/family/contracts/FC01-vesting/pascard/refund.pascard";
    "examples/family/contracts/FC02-hello-owner/pascard/port.pascard";
    "examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard";
    "examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard";
    "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard";
    "examples/family/contracts/FC05-vault-claim-cancel/pascard/claim.pascard";
    "examples/family/contracts/FC05-vault-claim-cancel/pascard/cancel.pascard";
    "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard";
      "examples/family/contracts/FC07-gift-simple/pascard/port.pascard";
    ]

(* ------------------------------------------------------------------ *)
(* Tests                                                               *)
(* ------------------------------------------------------------------ *)

let test_locked_fixture_parses _test_ctxt =
  assert_bool "locked fixture exists" (Sys.file_exists locked_fixture_path);
  let status, stdout, stderr = cli_parse locked_fixture_path in
  assert_equal ~msg:"locked fixture: exit" 0 status;
  assert_bool
    ("locked fixture: stderr should carry no diagnostics: "
    ^ String.escaped stderr)
    (String.trim stderr = "");
  assert_bool
    ("locked fixture: unexpected parse output: " ^ String.escaped stdout)
    (let expected =
       "name: FamilyVestingClaim\nparams: [ctx]\nbody: [require-cardano; \
        require-cardano; accept]\n"
     in
     String.equal expected stdout)

(* P-2: [parse] agrees with [check] on the locked surface. *)
let p2_timelock = {|program TimeLock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1790000000));
  accept
end.
|}

let p2_procedure = {|program FamilyVestingClaim;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;

procedure Policy;
begin
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
end;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;

  Policy;
  accept
end.
|}

let p2_gate = {|program Gate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  S: PlutusV3.MintingScript;
begin
  S :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  if StartsAtOrAfter(ctx.TxInfo.Validity, 1790000000) then accept else reject
end.
|}

let test_parse_agrees_with_check _test_ctxt =
  ignore (assert_parses_exit_0 ~label:"P-2 timelock" p2_timelock);
  ignore (assert_parses_exit_0 ~label:"P-2 procedure" p2_procedure);
  ignore (assert_parses_exit_0 ~label:"P-2 gate" p2_gate)

let test_parse_locked_syntax_error_located _test_ctxt =
  with_temp_source ~prefix:"qr_locked_bad"
    "program T;\nuses PlutusV3;\nplutus v3\nparams ctx: PlutusV3.ScriptContext;\nbegin\n  accept\nend.\n"
    (fun path ->
      let status, _stdout, stderr = cli_parse path in
      assert_equal ~msg:"locked syntax error: exit" 1 status;
      assert_bool
        ("PASC-EP-E002 expected: " ^ String.escaped stderr)
        (let sub = "PASC-EP-E002" in
         let n = String.length sub and m = String.length stderr in
         let rec go i = i + n <= m && (String.sub stderr i n = sub || go (i + 1)) in
         go 0))

let test_locked_header_shell _test_ctxt =
  ignore (assert_parses_exit_0 ~label:"locked header shell" locked_header_shell)

let test_locked_vars_and_assignments _test_ctxt =
  ignore
    (assert_parses_exit_0 ~label:"locked vars and assignments"
       locked_vars_and_assignments)

let test_locked_program_value_semantics _test_ctxt =
  let artifact = compile_artifact_or_fail ~label:"locked declared record" locked_declared_record in
  (* The c01 spending fixture embeds the inline vesting datum
     (Constr 0 [B beneficiary; I deadline]) — the exact datum shape the
     locked predicates read. *)
  let beneficiary, deadline =
    match Fx.c01_accept_fixture () with
    | Fx.Spending s -> (s.Fx.datum_beneficiary, s.Fx.deadline_posix_ms)
    | Fx.Minting _ -> assert_failure "c01 fixture is spending"
  in
  (* Accept: the datum beneficiary signs and validity starts at the datum
     deadline (inclusive lower bound). *)
  let accept_ctx =
    Fx.to_script_context_data ~signatories:[ beneficiary ]
      ~validity_lower:deadline
      (Fx.c01_accept_fixture ())
  in
  eval_accept artifact "locked accept (signer + at-deadline)" accept_ctx;
  (* Reject: an unrelated signer, even inside the validity window. *)
  let wrong_signer_ctx =
    Fx.to_script_context_data ~signatories:[ "intruder_pkh" ]
      ~validity_lower:deadline
      (Fx.c01_accept_fixture ())
  in
  eval_reject artifact "locked reject (wrong signer)" wrong_signer_ctx;
  (* Reject: the datum beneficiary signs but validity starts one tick
     before the datum deadline (StartsAtOrAfter is inclusive — t-1 fails). *)
  let early_ctx =
    Fx.to_script_context_data ~signatories:[ beneficiary ]
      ~validity_lower:(deadline - 1)
      (Fx.c01_accept_fixture ())
  in
  eval_reject artifact "locked reject (validity before deadline)" early_ctx

(* EP-PASCARD M1: the exact fixture now compiles on the new locked
   compiler — [uses VestingDatumV1] resolves to the embedded unit and
   the casts are checked. (WO-EP-PASCARD M1 changes the refusal pinned
   here on purpose.) Verdicts are covered in test_ep_locked_m1. *)
let test_exact_fixture_compiles _test_ctxt =
  assert_bool "locked fixture exists" (Sys.file_exists locked_fixture_path);
  let src = read_text locked_fixture_path in
  let out = Cabol_pascard.Pascard.compile_source src in
  (match out.Cabol_backend.Compile.artifacts with
  | Some _ -> ()
  | None ->
      assert_failure
        ("the exact locked fixture must compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics)));
  assert_equal ~msg:"fixture compile: no errors" [] (errors_of out)

let test_spot_unknown_header _test_ctxt =
  (* 'frobnicate' starts line 2 at column 1. *)
  assert_located_error ~label:"unknown IDENT header" ~line:2 ~col:1
    ~code:"PASC-E2320" spot_unknown_header

let test_spot_params_not_scriptcontext _test_ctxt =
  (* 'ctx' starts line 3 at column 8 ('params ' is 7 columns). *)
  assert_located_error ~label:"params type not ScriptContext" ~line:3 ~col:8
    ~code:"PASC-E2321" spot_params_not_scriptcontext

let test_spot_bad_context_operand _test_ctxt =
  (* 'ctx.SidInfo' starts line 14 at column 20
     ('  require(SignedBy(' is 19 columns). *)
  assert_located_error ~label:"bad context operand" ~line:14 ~col:20
    ~code:"PASC-E2321" spot_bad_context_operand

let test_spot_as_type_mismatch _test_ctxt =
  (* the assignment target starts line 8 at column 3 ('  SpendScript'). *)
  (* P-4: a single cast naming no purpose now routes to the locked
     compiler; same location, code PASC-EP-E006 (was PASC-E2321). *)
  assert_located_error ~label:"as-type mismatch" ~line:8 ~col:3
    ~code:"PASC-EP-E006" spot_as_type_mismatch

let test_route_register_regression _test_ctxt =
  List.iter
    (fun path ->
      assert_bool (path ^ " exists") (Sys.file_exists path);
      let status, _stdout, stderr = cli_parse path in
      assert_equal ~msg:(path ^ ": exit") 0 status;
      assert_bool
        (path ^ ": stderr should carry no diagnostics: "
        ^ String.escaped stderr)
        (String.trim stderr = ""))
    route_register_examples

let test_fc01_claim_still_residual _test_ctxt =
  let path =
    repo_path "examples/family/contracts/FC01-vesting/pascard/claim.pascard"
  in
  let src = read_text path in
  let out = Cabol_pascard.Pascard.compile_source src in
  match out.Cabol_backend.Compile.artifacts with
  | Some arts ->
      assert_bool "FC01-claim compiles to a residual artifact"
        (match arts.Cabol_backend.Backend_artifacts.residual_mode with
         | Some Cabol_backend.Backend_artifacts.Residual -> true
         | _ -> false)
  | None ->
      assert_failure
        ("FC01-claim no longer compiles: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let () =
  run_test_tt_main
    ("qr-locked-route" >::: [
         "locked fixture parses exit 0" >:: test_locked_fixture_parses;
         "P-2: parse agrees with check on locked sources"
         >:: test_parse_agrees_with_check;
         "P-2: locked syntax error is a located PASC-EP-E002"
         >:: test_parse_locked_syntax_error_located;
         "locked header trio parses" >:: test_locked_header_shell;
         "typed var section + downcast assignments parse"
         >:: test_locked_vars_and_assignments;
         "locked program value semantics (compile + evaluate)"
         >:: test_locked_program_value_semantics;
         "exact fixture compiles" >:: test_exact_fixture_compiles;
         "spot: unknown IDENT header located" >:: test_spot_unknown_header;
         "spot: params type not ScriptContext located"
         >:: test_spot_params_not_scriptcontext;
         "spot: bad context operand located" >:: test_spot_bad_context_operand;
         "spot: as-type mismatch located" >:: test_spot_as_type_mismatch;
         "FC00-FC07 route register still parses exit 0"
         >:: test_route_register_regression;
         "FC01-claim still compiles to residual" >::
         test_fc01_claim_still_residual;
       ])
