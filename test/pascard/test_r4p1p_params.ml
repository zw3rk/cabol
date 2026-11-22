(* R4-P1/pascard lane (R4P1P) — PAS-26 script-parameter spelling on the
   SUB-PARAM-1 seam.

   Everything asserted here runs through the REAL production routes:
   Cabol_pascard.Pascard.compile_file (the exact function the `pascard compile --params`
   CLI calls), the explicit-purpose compiler (Ep_compile: parameters are
   the leading binders of the lowered entry, each read one decoded at
   entry), Compile.compile_from_cps steps 3b/3c/6b (binder-order law →
   audit honesty → pre-optimize leading-binder application), and
   value-level outcomes through the in-tree reference evaluator
   (Eval_reference) against the teaching ScriptContext blob (Sc_fixture).
   No structural smoke: every semantic claim is a verdict the evaluator
   reaches on a concrete instance.

   Port note (explicit-purpose staging, 2026-10-13): PAS-26 runs on the
   explicit-purpose compiler; the old parse-time state machine is deleted.
   A program that names [PlutusV3.ScriptContext] imports the unit
   ([uses PlutusV3;]); the locked header order is [uses], [plutus],
   [params]. A PaymentKeyHash parameter is a real 28-byte hash, decoded
   as a datum field of that type is, so the keys below are 28 bytes.

   The shared law under test (SUB-PARAM-1): a script parameter is a LEADING
   binder whose value is supplied at compile time from a deployment sidecar,
   never from source text; the applied instance is the only deployable
   artifact and its hash is the deployment hash; the channel is DATA ONLY
   and identity still arrives from the script context (FAM-2). *)

open OUnit2
open Cabol_backend
module Sc = Cabol_kernel.Sc_fixture
module Eval = Eval_reference
module Arts = Backend_artifacts

let pct_of (d : Diagnostic.t) = d.Diagnostic.code

let find_diag code diags = List.find_opt (fun d -> d.Diagnostic.code = code) diags

let contains (haystack : string) (needle : string) : bool =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub haystack i m = needle then true
    else go (i + 1)
  in
  m = 0 || go 0

(* ------------------------------------------------------------------ *)
(* Fixtures: sources + sidecars                                        *)
(* ------------------------------------------------------------------ *)

let signer_source =
  {|program FeeGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, fee));
  accept
end.
|}

let validity_source =
  {|program DeadlineGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; deadline: Integer;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
  accept
end.
|}

let both_source =
  {|program EscrowGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash; deadline: Integer;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, fee));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
  accept
end.
|}

let unused_data_param_source =
  (* A raw Data parameter is the (c) config carrier: declarable on the
     params line, valued by the sidecar, applied into the instance's
     derivation — with no consuming leg on this surface yet (PAS-26 law;
     R4-P2 carries the consuming rows). A program that declares it and
     imposes no other condition still compiles: the parameters are leading
     binders; the audit/applied split is observable. *)
  {|program DataCarrier;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; cfg: Data;
begin
  accept
end.
|}

let plain_locked_source =
  (* No parameters: the locked surface exactly as it shipped. Compiles must
     stay byte-identical to the pre-PAS-26 route (additive-only). *)
  {|program PlainLocked;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}

(* A PaymentKeyHash is 28 bytes (the new compiler checks the length, as
   it does for a datum field of that type): the test keys are the name
   padded with '_' to 28 bytes. *)
let key28 name = name ^ String.make (28 - String.length name) '_'

let hex_of_string s =
  String.concat ""
    (List.init (String.length s) (fun i ->
         Printf.sprintf "%02x" (Char.code s.[i])))

(* CBOR hex of the key as a byte string: 0x58 0x1c, then 28 bytes. *)
let cbor_key name = "581c" ^ hex_of_string (key28 name)

let ben = key28 "ben"
let mallory = key28 "mallory"
let cbor_ben = cbor_key "ben"
let cbor_mallory = cbor_key "mallory"
let cbor_one_key = cbor_key "1-key"

(* CBOR 0x19 0x1388 = 5000. *)
let cbor_int_5000 = "191388"

(* The pretty UPLC spelling of an applied byte-string Data constant
   (lane 91 r9b: the printer spells Data constructors uppercase, which
   is what the pinned evaluator parses). *)
let data_bytes_constant name =
  "(con data (B #" ^ hex_of_string (key28 name) ^ "))"

let sidecar_text entries =
  let entry (name, data) =
    Printf.sprintf "{\"name\": \"%s\", \"data\": \"%s\"}" name data
  in
  "{\"params\": [" ^ String.concat ", " (List.map entry entries) ^ "]}"

let digest_fee_ben = "f2661774c46e3235acab0c83227bbc654154ce293d95ea531a0b34d7832babb6"
let digest_deadline_5000 = "9e57e4c31e8d76ad1d3ed8f128ffb64dac7fa974ac186166f2d16c38dbde7ccc"

(* ------------------------------------------------------------------ *)
(* Harness                                                             *)
(* ------------------------------------------------------------------ *)

let compile_with_source ?sidecar:(sidecar : (string * string) option) source :
    Compile.compile_outcome =
  let src_path = Filename.temp_file "r4p1p_" ".pascard" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove src_path with _ -> ())
    (fun () ->
      let oc = open_out_bin src_path in
      output_string oc source;
      close_out oc;
      match sidecar with
      | None -> Cabol_pascard.Pascard.compile_file src_path
      | Some (path, text) ->
          Cabol_pascard.Pascard.compile_file ~params_sidecar:(path, text) src_path)

let artifacts_of (outcome : Compile.compile_outcome) :
    Arts.t =
  match outcome.Compile.artifacts with
  | Some arts -> arts
  | None ->
      failwith
        (Printf.sprintf "expected artifacts, got: %s"
           (String.concat "; "
              (List.map Diagnostic.to_string
                 outcome.Compile.diagnostics)))

let errors_in (outcome : Compile.compile_outcome) =
  List.filter
    (fun d -> d.Diagnostic.severity = Diagnostic.Error)
    outcome.Compile.diagnostics

(* The teaching Spending ScriptContext blob: the same fixture family the
   residual fragment walks (signer membership / validity lower bound) are
   evaluated against everywhere else in this package. *)
let teaching_ctx ?signatories:(signatories = [ ben ])
    ?validity_lower:(validity_lower = 2000) () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories ~validity_lower
    ~output_addrs:[]
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "r4p1p"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 1000; lovelace_have = 100; lovelace_need = 40;
         datum_beneficiary = "ben" })

let eval_on ?signatories ?validity_lower
    (arts : Arts.t) =
  Eval.evaluate_validator_with_data arts
    (teaching_ctx ?signatories ?validity_lower ())

(* ------------------------------------------------------------------ *)
(* Applied instance — shape, envelope, hash-after-apply                *)
(* ------------------------------------------------------------------ *)

let test_applied_instance_substitutes_sidecar_value _ =
  let sidecar = ("fee.sidecar.json", sidecar_text [ ("fee", cbor_ben) ]) in
  let outcome = compile_with_source ~sidecar signer_source in
  assert_equal [] (errors_in outcome)
    ~printer:(fun ds -> String.concat "\n" (List.map Diagnostic.to_string ds));
  let arts = artifacts_of outcome in
  (* The instance's ONLY leading binder is ctx: the fee binder is applied
     away and the sidecar value enters as a Data constant, decoded once. *)
  assert_bool
    "applied instance must keep the ctx binder"
    (contains arts.Arts.uplc_text "(lam ctx");
  assert_bool
    "applied instance must not keep the fee binder"
    (not (contains arts.Arts.uplc_text "(lam fee"));
  assert_bool
    "the sidecar value must appear as the applied Data constant b(ben)"
    (contains arts.Arts.uplc_text (data_bytes_constant "ben"));
  (* Envelope: applied mode + declared name + pinned canonical digest. *)
  (match arts.Arts.script_params_info with
   | None -> assert_failure "script_params_info missing on the applied instance"
   | Some info ->
       assert_equal Arts.Params_applied
         info.params_mode
         ~printer:Arts.string_of_params_mode;
       assert_equal [ "fee" ] info.params_names
         ~printer:(String.concat ",");
       assert_equal digest_fee_ben info.params_digest ~printer:(fun d -> d))

let test_hash_after_apply_distinguishes_instances _ =
  let compile fee =
    artifacts_of
      (compile_with_source
         ~sidecar:("s.json", sidecar_text [ ("fee", fee) ])
         signer_source)
  in
  let ben = compile cbor_ben and mallory = compile cbor_mallory in
  (* hash-after-apply: different sidecar values for the same source are
     different deployable instances. *)
  assert_bool
    "fee=ben and fee=mallory instances must have different deployment hashes"
    (ben.Arts.build_fingerprint <> mallory.Arts.build_fingerprint);
  (* Same sidecar, two compiles: byte-identical instance, byte-identical
     fingerprint (determinism). *)
  let ben_again = compile cbor_ben in
  assert_equal ben.Arts.uplc_text ben_again.Arts.uplc_text
    ~msg:"same program + same sidecar must be byte-identical" ~printer:(fun s -> s);
  assert_equal ben.Arts.build_fingerprint
    ben_again.Arts.build_fingerprint
    ~printer:(fun s -> s)

(* ------------------------------------------------------------------ *)
(* Value-level: the sidecar value changes the verdict                  *)
(* ------------------------------------------------------------------ *)

let test_signer_leg_value_level _ =
  let compile fee =
    artifacts_of
      (compile_with_source
         ~sidecar:("s.json", sidecar_text [ ("fee", fee) ])
         signer_source)
  in
  (* Deployed instance with fee = ben: a tx signed by ben accepts. *)
  let ben_instance = compile cbor_ben in
  let outcome = eval_on ~signatories:[ ben ] ben_instance in
  assert_bool "instance(fee=ben) must accept a ben-signed tx"
    (Eval.is_unit_success outcome);
  (* The same deployed instance rejects a tx nobody signed. *)
  let outcome = eval_on ~signatories:[ mallory ] ben_instance in
  assert_bool "instance(fee=ben) must reject a mallory-signed tx"
    (Eval.is_failure outcome);
  (* A DIFFERENT deployment of the same source — fee = mallory — flips the
     required signer. *)
  let mallory_instance = compile cbor_mallory in
  let outcome = eval_on ~signatories:[ mallory ] mallory_instance in
  assert_bool "instance(fee=mallory) must accept a mallory-signed tx"
    (Eval.is_unit_success outcome);
  let outcome = eval_on ~signatories:[ ben ] mallory_instance in
  assert_bool "instance(fee=mallory) must reject a ben-signed tx"
    (Eval.is_failure outcome)

let test_validity_leg_value_level _ =
  let compile deadline =
    artifacts_of
      (compile_with_source
         ~sidecar:("s.json", sidecar_text [ ("deadline", deadline) ])
         validity_source)
  in
  (* deadline = 5000 (POSIX ms): validity lower 5000 satisfies >=, 1000 does
     not — the sidecar integer IS the validity bound. *)
  let instance = compile cbor_int_5000 in
  assert_bool "instance(deadline=5000) must accept validity lower 5000"
    (Eval.is_unit_success
       (eval_on ~validity_lower:5000 instance));
  assert_bool "instance(deadline=5000) must reject validity lower 1000"
    (Eval.is_failure
       (eval_on ~validity_lower:1000 instance));
  (* Recompiling with deadline = 1000 accepts at 1000 — the value, not the
     source, decides. *)
  let early_instance =
    compile "1903e8" (* CBOR 0x19 0x03e8 = 1000 *)
  in
  assert_bool "instance(deadline=1000) must accept validity lower 1000"
    (Eval.is_unit_success
       (eval_on ~validity_lower:1000 early_instance))

let test_both_legs_compose_and_apply_in_order _ =
  let sidecar =
    ( "s.json",
      sidecar_text [ ("fee", cbor_ben); ("deadline", cbor_int_5000) ] )
  in
  let outcome = compile_with_source ~sidecar both_source in
  assert_equal [] (errors_in outcome)
    ~printer:(fun ds -> String.concat "\n" (List.map Diagnostic.to_string ds));
  let arts = artifacts_of outcome in
  (match arts.Arts.script_params_info with
   | None -> assert_failure "composed instance must record params info"
   | Some info ->
       assert_equal [ "fee"; "deadline" ] info.params_names
         ~printer:(String.concat ",");
       assert_bool
         "the composed digest must be the two-parameter canonical digest"
         (info.params_digest <> digest_fee_ben
         && info.params_digest <> digest_deadline_5000);
       assert_equal Arts.Params_applied
         info.params_mode
         ~printer:Arts.string_of_params_mode);
  assert_bool "both values must be applied (no fee/deadline binders remain)"
    (not (contains arts.Arts.uplc_text "(lam fee")
    && not (contains arts.Arts.uplc_text "(lam deadline"));
  (* Both legs enforced: right signer + late enough accepts; right signer +
     too early rejects. *)
  assert_bool "composed instance (ben, 5000) accepts (ben signed, lower 5000)"
    (Eval.is_unit_success
       (eval_on ~signatories:[ ben ] ~validity_lower:5000 arts));
  assert_bool "composed instance (ben, 5000) rejects validity lower 1000"
    (Eval.is_failure
       (eval_on ~signatories:[ ben ] ~validity_lower:1000 arts));
  assert_bool "composed instance (ben, 5000) rejects a mallory-signed tx"
    (Eval.is_failure
       (eval_on ~signatories:[ mallory ] ~validity_lower:5000 arts))

(* ------------------------------------------------------------------ *)
(* Audit honesty — declared without a sidecar is NOT deployable        *)
(* ------------------------------------------------------------------ *)

let test_no_sidecar_keeps_curried_audit_form_with_warning _ =
  let outcome = compile_with_source signer_source in
  let arts = artifacts_of outcome in
  (* The R4-P0 substrate audit warning names the unvalued parameters and
     the not-deployable law; the frontend threads the declared list as
     declared-unvalued, so the envelope records audit mode. *)
  assert_bool "audit compile must carry BE-PARAM-AUDIT"
    (List.exists
       (fun d ->
         d.Diagnostic.code = "BE-PARAM-AUDIT"
         && d.Diagnostic.severity
            = Diagnostic.Warning)
       outcome.Compile.diagnostics);
  (match arts.Arts.script_params_info with
   | None -> assert_failure "audit compile must still record params info"
   | Some info ->
       assert_equal Arts.Params_audit
         info.params_mode
         ~printer:Arts.string_of_params_mode;
       assert_equal [ "fee" ] info.params_names ~printer:(String.concat ","));
  (* The audit form keeps the fee binder: the full curried shape, never to
     be deployed or hashed for deployment. *)
  assert_bool "audit form must keep the leading fee binder"
    (contains arts.Arts.uplc_text "(lam fee")

let test_unused_data_param_applies_from_sidecar _ =
  (* I 50 = CBOR 0x18 0x32. *)
  let sidecar = ("s.json", sidecar_text [ ("cfg", "1832") ]) in
  let applied =
    artifacts_of (compile_with_source ~sidecar unused_data_param_source)
  in
  (match applied.Arts.script_params_info with
   | None -> assert_failure "applied data-carrier instance must record params info"
   | Some info ->
       assert_equal Arts.Params_applied
         info.params_mode
         ~printer:Arts.string_of_params_mode;
       assert_equal [ "cfg" ] info.params_names
         ~printer:(String.concat ","));
  (* Applied: ctx is the only binder left; the substituted constant is dead
     (nothing reads cfg), so the optimizer's DCE legitimately drops it —
     the digest records which values were applied, the instance hash stays
     value-independent for an unread parameter. Both truths hold:
     determinism (same sidecar → same bytes) and digest provenance. *)
  assert_bool "applied instance keeps only ctx"
    (contains applied.Arts.uplc_text "(lam ctx"
    && not (contains applied.Arts.uplc_text "(lam cfg"));
  let applied_again =
    artifacts_of (compile_with_source ~sidecar unused_data_param_source)
  in
  assert_equal applied.Arts.uplc_text applied_again.Arts.uplc_text
    ~msg:"same sidecar → byte-identical instance" ~printer:(fun s -> s);
  let other =
    artifacts_of
      (compile_with_source
         ~sidecar:("s.json", sidecar_text [ ("cfg", "1833") ])
         unused_data_param_source)
  in
  assert_bool
    "the envelope digest distinguishes sidecar values even when the unread \
     constant is DCE'd"
    (applied.Arts.script_params_info
     <> other.Arts.script_params_info)

(* ------------------------------------------------------------------ *)
(* Additive-only: no-declaration behavior is unchanged                 *)
(* ------------------------------------------------------------------ *)

let test_plain_program_sidecar_free_is_unchanged _ =
  let outcome = compile_with_source plain_locked_source in
  assert_equal [] (errors_in outcome)
    ~printer:(fun ds -> String.concat "\n" (List.map Diagnostic.to_string ds));
  let arts = artifacts_of outcome in
  assert_bool "no params declared → no params info"
    (arts.Arts.script_params_info = None);
  assert_bool "plain compile carries no audit warning"
    (not
       (List.exists
          (fun d -> d.Diagnostic.code = "BE-PARAM-AUDIT")
          outcome.Compile.diagnostics));
  (* The same source with an explicitly EMPTY sidecar compiles to the same
     instance (an empty sidecar matches the empty declared list). *)
  let outcome_empty =
    compile_with_source
      ~sidecar:("empty.json", "{\"params\": []}")
      plain_locked_source
  in
  assert_equal (artifacts_of outcome).Arts.uplc_text
    (artifacts_of outcome_empty).Arts.uplc_text
    ~msg:"explicitly empty sidecar on a param-free program is a plain compile"
    ~printer:(fun s -> s)

(* ------------------------------------------------------------------ *)
(* Located refusals — spelling malformations (parse surface)           *)
(* ------------------------------------------------------------------ *)

let check_parse_refusal source code ~line ~col _ =
  let src_path = Filename.temp_file "r4p1p_bad_" ".pascard" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove src_path with _ -> ())
    (fun () ->
      let oc = open_out_bin src_path in
      output_string oc source;
      close_out oc;
      let outcome = Cabol_pascard.Pascard.compile_file src_path in
      match find_diag code outcome.Compile.diagnostics with
      | None ->
          assert_failure
            (Printf.sprintf "expected %s; got: %s" code
               (String.concat "; "
                  (List.map pct_of outcome.Compile.diagnostics)))
      | Some d ->
          let loc =
            match d.Diagnostic.primary with
            | Some loc ->
                Printf.sprintf "%d:%d" loc.Diagnostic.line_start
                  loc.Diagnostic.col_start
            | None -> "<none>"
          in
          assert_equal (Printf.sprintf "%d:%d" line col) loc
            ~msg:(Printf.sprintf "%s must be located at the offending form" code)
            ~printer:(fun s -> s);
          assert_bool
            "a spelling refusal must be an Error"
            (d.Diagnostic.severity = Diagnostic.Error))

let test_refuses_unknown_parameter_type _ =
  (* The type word `Voltage` starts at col 42 of the params line. *)
  check_parse_refusal
    {|program Bad;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: Voltage;
begin
  accept
end.
|}
    "PASC-EP-E005" ~line:4 ~col:42 ()

let test_refuses_duplicate_parameter_name _ =
  (* Located at the second `fee` (col 58), the redeclared name. *)
  check_parse_refusal
    {|program Dup;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash; fee: Integer;
begin
  accept
end.
|}
    "PASC-EP-E013" ~line:4 ~col:58 ()

let test_refuses_parameter_named_like_context _ =
  (* The second `ctx` starts at col 37. *)
  check_parse_refusal
    {|program Shadow;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; ctx: PaymentKeyHash;
begin
  accept
end.
|}
    "PASC-EP-E013" ~line:4 ~col:37 ()

let test_refuses_script_parameter_before_context _ =
  (* The first params item is the context binding. A script-parameter
     type there refuses at the type (col 13), naming the context law. *)
  check_parse_refusal
    {|program Bare;
uses PlutusV3;
plutus v3;
params fee: PaymentKeyHash; ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}
    "PASC-EP-E005" ~line:4 ~col:13 ()

let test_refuses_unknown_parameter_in_leg _ =
  (* The operand `owner` starts at col 32 on the require line. *)
  check_parse_refusal
    {|program UnknownLeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash;
begin
  require(SignedBy(ctx.TxInfo, owner));
  accept
end.
|}
    "PASC-EP-E008" ~line:6 ~col:32 ()

let test_refuses_wrong_element_in_leg _ =
  (* An Integer parameter cannot stand in the SignedBy leg (the use site
     is col 32). *)
  check_parse_refusal
    {|program WrongElement;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: Integer;
begin
  require(SignedBy(ctx.TxInfo, fee));
  accept
end.
|}
    "PASC-EP-E008" ~line:6 ~col:32 ()

let test_refuses_data_parameter_in_leg _ =
  (* Raw Data is opaque: no leg reads it; using one refuses located. *)
  check_parse_refusal
    {|program DataLeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; blob: Data;
begin
  require(SignedBy(ctx.TxInfo, blob));
  accept
end.
|}
    "PASC-EP-E008" ~line:6 ~col:32 ()

(* ------------------------------------------------------------------ *)
(* Located refusals — sidecar contract (BE-PARAM codes via the seam)    *)
(* ------------------------------------------------------------------ *)

let test_sidecar_unknown_name_refuses _ =
  let outcome =
    compile_with_source
      ~sidecar:("s.json", sidecar_text [ ("owner", cbor_ben) ])
      signer_source
  in
  assert_bool "unknown sidecar name must refuse (BE-PARAM-NAME)"
    (find_diag "BE-PARAM-NAME" outcome.Compile.diagnostics <> None)

let test_sidecar_arity_mismatch_refuses _ =
  let outcome =
    compile_with_source
      ~sidecar:
        ( "s.json",
          sidecar_text
            [ ("fee", cbor_ben); ("deadline", cbor_int_5000) ] )
      signer_source
  in
  assert_bool "extra sidecar entries must refuse (BE-PARAM-ARITY)"
    (find_diag "BE-PARAM-ARITY" outcome.Compile.diagnostics <> None)

let test_sidecar_bad_data_refuses _ =
  let outcome =
    compile_with_source
      ~sidecar:("s.json", sidecar_text [ ("fee", "zznot-hex") ])
      signer_source
  in
  assert_bool "non-Data hex must refuse (BE-PARAM-DATA)"
    (find_diag "BE-PARAM-DATA" outcome.Compile.diagnostics <> None)

let test_sidecar_malformed_json_refuses _ =
  let outcome =
    compile_with_source
      ~sidecar:("s.json", "{not json") signer_source
  in
  assert_bool "malformed sidecar JSON must refuse (BE-PARAM-SIDECAR)"
    (find_diag "BE-PARAM-SIDECAR" outcome.Compile.diagnostics <> None)

let test_sidecar_on_parameter_free_program_refuses _ =
  let outcome =
    compile_with_source
      ~sidecar:("s.json", sidecar_text [ ("fee", cbor_ben) ])
      plain_locked_source
  in
  assert_bool
    "a sidecar entry for a program declaring no parameters must refuse \
     (BE-PARAM-ARITY)"
    (find_diag "BE-PARAM-ARITY" outcome.Compile.diagnostics <> None)

(* ------------------------------------------------------------------ *)
(* CLI: the --params flag wires the same seam (process-level)          *)
(* ------------------------------------------------------------------ *)

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let pascard_exe =
  Filename.concat project_root "_build/default/src/pascard/pascard_main.exe"

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let data = really_input_string ic n in
  close_in ic;
  data

let run_cli args =
  let stdout_path = Filename.temp_file "r4p1p_cli_out_" ".txt" in
  let stderr_path = Filename.temp_file "r4p1p_cli_err_" ".txt" in
  let code =
    let stdout_fd = Unix.openfile stdout_path [ Unix.O_WRONLY ] 0o600 in
    let stderr_fd = Unix.openfile stderr_path [ Unix.O_WRONLY ] 0o600 in
    Fun.protect
      ~finally:(fun () ->
        Unix.close stdout_fd;
        Unix.close stderr_fd)
      (fun () ->
        let pid =
          Unix.create_process pascard_exe
            (Array.of_list (pascard_exe :: args))
            (* stdin, stdout, stderr — the CLI never reads stdin. *)
            stdout_fd stdout_fd stderr_fd
        in
        match Unix.waitpid [] pid with
        | _, Unix.WEXITED c -> c
        | _, Unix.WSIGNALED s -> 128 + s
        | _, Unix.WSTOPPED s -> 128 + s)
  in
  let out = read_file stdout_path and err = read_file stderr_path in
  (try Sys.remove stdout_path with _ -> ());
  (try Sys.remove stderr_path with _ -> ());
  (code, out, err)

let test_cli_params_flag_end_to_end _ =
  if not (Sys.file_exists pascard_exe) then
    skip_if true "pascard_main.exe not built"
  else
    let dir = Filename.get_temp_dir_name () in
    let src = Filename.concat dir "r4p1p_cli_gate.pascard" in
    let sidecar = Filename.concat dir "r4p1p_cli_fee.json" in
    let out_uplc = Filename.concat dir "r4p1p_cli_gate.uplc" in
    Fun.protect
      ~finally:(fun () ->
        List.iter (fun p -> try Sys.remove p with _ -> ()) [ src; sidecar; out_uplc ])
      (fun () ->
        write_file src signer_source;
        write_file sidecar (sidecar_text [ ("fee", cbor_one_key) ]);
        let code, out, err = run_cli
            [ "compile"; src; "-o"; out_uplc; "--params"; sidecar ] in
        assert_equal 0 code
          ~msg:(Printf.sprintf "compile --params must exit 0 (stderr: %s)" err)
          ~printer:string_of_int;
        assert_bool
          (Printf.sprintf
             "stamp line must be emitted (code=%d, stdout=%S, stderr_tail=%S)"
             code out
             (let n = String.length err in
              String.sub err (max 0 (n - 300)) (min 300 n)))
          (contains out "ok");
        let applied = read_file out_uplc in
        assert_bool "CLI instance must carry the sidecar constant"
          (contains applied (data_bytes_constant "1-key"));
        assert_bool "CLI instance must keep only ctx"
          (not (contains applied "(lam fee"));
        (* Determinism across processes: the same CLI invocation is
           byte-identical. *)
        let out2 = Filename.concat dir "r4p1p_cli_gate2.uplc" in
        let code2, _, _ = run_cli
            [ "compile"; src; "-o"; out2; "--params"; sidecar ] in
        assert_equal 0 code2 ~printer:string_of_int;
        assert_equal applied (read_file out2)
          ~msg:"cross-process determinism: same source + same sidecar → \
                byte-identical applied instance"
          ~printer:(fun s -> s);
        Sys.remove out2;
        (* Missing sidecar file: a CLI usage error, not a crash. *)
        let code3, _, err3 = run_cli
            [ "compile"; src; "-o"; out_uplc; "--params"; "/nonexistent/x.json" ]
        in
        assert_bool "missing --params file must exit nonzero"
          (code3 <> 0);
        assert_bool "missing --params file must name the sidecar error"
          (contains err3 "BE-PARAM-SIDECAR"))

let test_cli_params_flag_duplicate_refuses _ =
  if not (Sys.file_exists pascard_exe) then
    skip_if true "pascard_main.exe not built"
  else
    let dir = Filename.get_temp_dir_name () in
    let src = Filename.concat dir "r4p1p_cli_dup.pascard" in
    let sidecar = Filename.concat dir "r4p1p_cli_dup.json" in
    Fun.protect
      ~finally:(fun () ->
        List.iter (fun p -> try Sys.remove p with _ -> ()) [ src; sidecar ])
      (fun () ->
        write_file src signer_source;
        write_file sidecar (sidecar_text [ ("fee", cbor_ben) ]);
        let code, _, err =
          run_cli
            [ "compile"; src; "--params"; sidecar; "--params"; sidecar ]
        in
        assert_bool "duplicate --params must exit nonzero" (code <> 0);
        assert_bool "duplicate --params must say so" (contains err "duplicate --params"))

let suite =
  "r4p1p-pas26-params"
  >::: [
         "applied instance: sidecar value substituted, ctx sole binder, \
          envelope applied + pinned digest"
         >:: test_applied_instance_substitutes_sidecar_value;
         "hash-after-apply distinguishes instances; same sidecar is \
          byte-identical"
         >:: test_hash_after_apply_distinguishes_instances;
         "signer leg: the sidecar key decides who must sign"
         >:: test_signer_leg_value_level;
         "validity leg: the sidecar integer IS the validity bound"
         >:: test_validity_leg_value_level;
         "both legs compose; declaration order; both enforced"
         >:: test_both_legs_compose_and_apply_in_order;
         "no sidecar: curried audit form + BE-PARAM-AUDIT, never deployable"
         >:: test_no_sidecar_keeps_curried_audit_form_with_warning;
         "raw Data parameter: applied from the sidecar, digest provenance"
         >:: test_unused_data_param_applies_from_sidecar;
         "no declaration: plain compile unchanged; empty sidecar is plain"
         >:: test_plain_program_sidecar_free_is_unchanged;
         "refuses unknown parameter type (PASC-EP-E005, located)"
         >:: test_refuses_unknown_parameter_type;
         "refuses duplicate parameter name (PASC-EP-E013)"
         >:: test_refuses_duplicate_parameter_name;
         "refuses parameter named like the context (PASC-EP-E013)"
         >:: test_refuses_parameter_named_like_context;
         "refuses a script parameter before the context (PASC-EP-E005)"
         >:: test_refuses_script_parameter_before_context;
         "refuses unknown parameter in a leg (PASC-EP-E008, located)"
         >:: test_refuses_unknown_parameter_in_leg;
         "refuses Integer parameter in the SignedBy leg (PASC-EP-E008)"
         >:: test_refuses_wrong_element_in_leg;
         "refuses raw Data parameter in a leg (PASC-EP-E008, opaque)"
         >:: test_refuses_data_parameter_in_leg;
         "sidecar unknown name refuses (BE-PARAM-NAME)"
         >:: test_sidecar_unknown_name_refuses;
         "sidecar count mismatch refuses (BE-PARAM-ARITY)"
         >:: test_sidecar_arity_mismatch_refuses;
         "sidecar non-Data hex refuses (BE-PARAM-DATA)"
         >:: test_sidecar_bad_data_refuses;
         "sidecar malformed JSON refuses (BE-PARAM-SIDECAR)"
         >:: test_sidecar_malformed_json_refuses;
         "sidecar on a parameter-free program refuses (BE-PARAM-ARITY)"
         >:: test_sidecar_on_parameter_free_program_refuses;
         "CLI --params: applied instance, cross-process determinism, missing \
          file refusal"
         >:: test_cli_params_flag_end_to_end;
         "CLI --params duplicate flag refuses"
         >:: test_cli_params_flag_duplicate_refuses;
       ]

let () = run_test_tt_main suite
