(** EP-CABOL lane tests: explicit purpose (M1), R1/R2 (M2).

    Evidence rule: compile through the same steps as [cabol compile]
    (parse, [Validator.validate_program], CPS, backend), then evaluate
    with [Eval_reference.evaluate_validator_with_data]. Context helpers
    are copied from [test/pascard/test_gen10_context_purpose.ml]. *)

open OUnit2

module A = Cabol_common.Ast
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module Eval = Cabol_backend.Eval_reference
module Backend = Cabol_backend

(* ------------------------------------------------------------------ *)
(* File helpers (tests run from the workspace root via the dune stanza) *)
(* ------------------------------------------------------------------ *)

let read_file path =
  let channel = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let fc01_spending_src () = read_file "test/fixtures/ep_purpose/fc01_spending.cabol"

let cu201_mint_src () = read_file "test/fixtures/ep_purpose/cu201_mint.cabol"

let locked_fc01_src () =
  read_file "test/family/locked_fc01/family_vesting_claim.cabol"

let ref_cabol_src () =
  read_file "examples/family/contracts/FC01-vesting/cabol/ref.cabol"

(* ------------------------------------------------------------------ *)
(* CLI-steps compile                                                  *)
(* ------------------------------------------------------------------ *)

let parse_ok ~label source =
  match Cabol_parser.Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse failed: %s" label
           (Cabol_parser.Parse.format_error err))

let validation_errors program =
  match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> []
  | Cabol_validation.Validator.Invalid issues ->
      List.filter
        (fun (e : Cabol_validation.Validator.validation_error) ->
          e.severity = Cabol_validation.Validator.Error)
        issues

let validation_codes program =
  List.map
    (fun (e : Cabol_validation.Validator.validation_error) -> e.code)
    (validation_errors program)

let assert_has_code ~label program code =
  let codes = validation_codes program in
  assert_bool
    (Printf.sprintf "%s: expected code %s among [%s]" label code
       (String.concat "; " codes))
    (List.mem code codes)

let assert_valid ~label program =
  let errors = validation_errors program in
  assert_bool
    (Printf.sprintf "%s: expected Valid, got [%s]" label
       (String.concat "; "
          (List.map
             (fun (e : Cabol_validation.Validator.validation_error) ->
               e.code ^ ": " ^ e.message)
             errors)))
    (errors = [])

(** Same steps as [cabol compile]: parse, validate, CPS (which runs the
    type checker), field analysis, backend. [~params_path] supplies the
    deployment sidecar for a program declaring SCRIPT-PARAMETERS
    (CBL-41): without valued parameters the backend emits the curried
    audit form (leading binders unapplied), which is not the deployable
    1-argument validator these tests evaluate. *)
let compile_cli ~label ?params_path source =
  let program = parse_ok ~label source in
  assert_valid ~label program;
  let script_params =
    match params_path with
    | None -> []
    | Some path ->
        let declared = List.map fst program.A.script_parameters in
        (match
           Backend.Apply_params.parse_and_bind ~declared ~path
             ~text:(read_file path)
         with
        | Ok params -> params
        | Error diags ->
            assert_failure
              (Printf.sprintf "%s: params sidecar refused: %s" label
                 (String.concat "; "
                    (List.map Backend.Diagnostic.to_string diags))))
  in
  let cps = Cabol_cps.Transform.transform_program program in
  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
  let input : Backend.Backend_input.t =
    { program = cps;
      source_files = [];
      field_strategy = Backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None }
  in
  let config =
    { (Backend.Backend_config.default ()) with script_params }
  in
  let outcome = Backend.Compile.compile_from_cps config input in
  match outcome.Backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (Printf.sprintf "%s: backend produced no artifacts: %s" label
           (String.concat "; "
              (List.map Backend.Diagnostic.to_string
                 outcome.Backend.Compile.diagnostics)))

type verdict = Accept | Reject of string

let eval_verdict artifact data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success _ -> Accept
  | Eval.Failure message -> Reject message
  | Eval.Unsupported message -> assert_failure ("unsupported eval: " ^ message)

let assert_accept ~label artifact data =
  match eval_verdict artifact data with
  | Accept -> ()
  | Reject message ->
      assert_failure (Printf.sprintf "%s: expected accept, got reject: %s" label message)

let assert_reject ~label artifact data =
  match eval_verdict artifact data with
  | Reject _ -> ()
  | Accept -> assert_failure (Printf.sprintf "%s: expected reject, got accept" label)

(* ------------------------------------------------------------------ *)
(* Script contexts (copied from test_gen10_context_purpose.ml)        *)
(* ------------------------------------------------------------------ *)

let known_purposes =
  [ Purpose.Spending;
    Purpose.Minting;
    Purpose.Rewarding;
    Purpose.Certifying;
    Purpose.Voting;
    Purpose.Proposing ]

let purpose_label = function
  | Purpose.Spending -> "spending"
  | Purpose.Minting -> "minting"
  | Purpose.Rewarding -> "rewarding"
  | Purpose.Certifying -> "certifying"
  | Purpose.Voting -> "voting"
  | Purpose.Proposing -> "proposing"

let pubkey_credential pkh = (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ]) : U.data)
let dummy_tx_cert = (U.Constr (Z.zero, [ pubkey_credential "cert-cred" ]) : U.data)
let dummy_voter = (U.Constr (Z.zero, [ pubkey_credential "voter-pkh" ]) : U.data)
let dummy_proposal_procedure =
  (U.Constr (Z.zero, [ U.I Z.zero; pubkey_credential "proposal-cred" ]) : U.data)

let policy28 = String.make 28 'p'

(** The fixture's beneficiary. A declared PAYMENT-KEY-HASH is 28 bytes, so
    the fixture's own 19-byte stand-in is replaced by a 28-byte hash here
    (the context, not the assertions: a hash of another length is
    malformed against the program's declaration). *)
let c01_beneficiary = String.make 28 'b'

let c01_accept_fixture () =
  match Fx.c01_accept_fixture () with
  | Fx.Spending s -> Fx.Spending { s with Fx.datum_beneficiary = c01_beneficiary }
  | other -> other

let spending_base_ctx () =
  Fx.to_script_context_data
    ~signatories:[ c01_beneficiary ]
    ~validity_lower:1001 (c01_accept_fixture ())

let script_info_of_purpose purpose =
  match purpose with
  | Purpose.Spending -> (
      match spending_base_ctx () with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> assert_failure "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting ->
      (U.Constr (Z.of_int P.ScriptInfo.minting_tag, [ U.B (Bytes.of_string policy28) ]) : U.data)
  | Purpose.Rewarding ->
      (U.Constr
        (Z.of_int P.ScriptInfo.rewarding_tag, [ pubkey_credential "reward-cred" ]) : U.data)
  | Purpose.Certifying ->
      (U.Constr (Z.of_int P.ScriptInfo.certifying_tag, [ U.I Z.zero; dummy_tx_cert ]) : U.data)
  | Purpose.Voting ->
      (U.Constr (Z.of_int P.ScriptInfo.voting_tag, [ dummy_voter ]) : U.data)
  | Purpose.Proposing ->
      (U.Constr
        (Z.of_int P.ScriptInfo.proposing_tag,
         [ U.I Z.zero; dummy_proposal_procedure ]) : U.data)

let with_script_info (base : U.data) script_info =
  match base with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      (U.Constr (tag, [ txinfo; redeemer; script_info ]) : U.data)
  | _ -> assert_failure "base is not a ScriptContext Constr"

let context_of_purpose base purpose = with_script_info base (script_info_of_purpose purpose)

(** A script info that is not a constructor at all. *)
let malformed_script_info = U.I Z.zero

let malformed_ctx base = with_script_info base malformed_script_info

(* ------------------------------------------------------------------ *)
(* M1 validation tests                                                *)
(* ------------------------------------------------------------------ *)

let r1_ok_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. R1-OK.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC 9(2) VALUE 0.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT R1-OK.
|}

let context_no_paragraph_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. NO-PARA-CTX.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX-INFO.
   10 FILLER PIC X(1).
05 REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
MAIN.
    ACCEPT.
END CONTRACT NO-PARA-CTX.
|}

let numeric_tag_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. NUMERIC-TAG.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
05 TX-INFO USAGE DATA TAG 0.
05 REDEEMER USAGE DATA.
05 SPENDING-INFO USAGE DATA TAG 1.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
MAIN.
    ACCEPT.
END CONTRACT NUMERIC-TAG.
|}

let mismatch_tag_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. MISMATCH-TAG.
SCRIPT-PURPOSE. MINTING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
05 TX-INFO USAGE DATA TAG 0.
05 REDEEMER USAGE DATA.
05 SPENDING-INFO USAGE DATA TAG SPENDING.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
MAIN.
    ACCEPT.
END CONTRACT MISMATCH-TAG.
|}

let bad_using_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-USING.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX-INFO.
   10 FILLER PIC X(1).
05 REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
PROCEDURE DIVISION USING NOPE.
MAIN.
    ACCEPT.
END CONTRACT BAD-USING.
|}

let midnight_paragraph_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. MIDNIGHT-PARA.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LINKAGE SECTION.
01 CTX.
   05 X PIC 9(2).
PROCEDURE DIVISION.
ENTRY-POINT MAIN USING CTX.
    ACCEPT.
END CONTRACT MIDNIGHT-PARA.
|}

let any_paragraph_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. ANY-PARA.
SCRIPT-PURPOSE. ANY.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX-INFO.
   10 FILLER PIC X(1).
05 REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
MAIN.
    ACCEPT.
END CONTRACT ANY-PARA.
|}

let contains haystack needle =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let test_r1_shape_valid _ =
  assert_valid ~label:"r1-shape" (parse_ok ~label:"r1-ok" r1_ok_src)

let test_context_no_paragraph_rejected _ =
  let program = parse_ok ~label:"no-para" context_no_paragraph_src in
  assert_has_code ~label:"no-para" program "PURP001"

let test_numeric_tag_refused _ =
  let program = parse_ok ~label:"numeric-tag" numeric_tag_src in
  assert_has_code ~label:"numeric-tag" program "PURP002";
  let errors = validation_errors program in
  let messages =
    String.concat "\n"
      (List.map
         (fun (e : Cabol_validation.Validator.validation_error) -> e.message)
         errors)
  in
  assert_bool "PURP002 must name the word SPENDING" (contains messages "SPENDING")

let test_mismatch_tag_refused _ =
  let program = parse_ok ~label:"mismatch" mismatch_tag_src in
  assert_has_code ~label:"mismatch" program "PURP003"

let test_bad_using_refused _ =
  let program = parse_ok ~label:"bad-using" bad_using_src in
  assert_has_code ~label:"bad-using" program "PURP004"

let test_fc01_copy_valid _ =
  assert_valid ~label:"fc01-copy" (parse_ok ~label:"fc01-copy" (fc01_spending_src ()))

let test_ref_cabol_valid _ =
  assert_valid ~label:"ref" (parse_ok ~label:"ref" (ref_cabol_src ()))

let test_midnight_paragraph_still_refused _ =
  let program = parse_ok ~label:"midnight-para" midnight_paragraph_src in
  assert_has_code ~label:"midnight-para" program "TARGET009"

let test_any_paragraph_parses _ =
  let program = parse_ok ~label:"any-para" any_paragraph_src in
  assert_valid ~label:"any-para" program

(* ------------------------------------------------------------------ *)
(* M1 eval tests: FC01 copy, six-purpose matrix + malformed           *)
(* ------------------------------------------------------------------ *)

let fc01_accept_ctx () = spending_base_ctx ()

let fc01_unsigned_ctx () =
  Fx.to_script_context_data ~signatories:[] ~validity_lower:1001
    (c01_accept_fixture ())

let fc01_early_ctx () =
  Fx.to_script_context_data ~signatories:[ c01_beneficiary ] ~validity_lower:0
    (c01_accept_fixture ())

let test_fc01_accept _ =
  let artifact = compile_cli ~label:"fc01-copy" (fc01_spending_src ()) in
  assert_accept ~label:"fc01 signed+in-window" artifact (fc01_accept_ctx ())

let test_fc01_reject_unsigned_early _ =
  let artifact = compile_cli ~label:"fc01-copy" (fc01_spending_src ()) in
  assert_reject ~label:"fc01 unsigned" artifact (fc01_unsigned_ctx ());
  assert_reject ~label:"fc01 early" artifact (fc01_early_ctx ())

let test_fc01_purpose_matrix _ =
  let artifact = compile_cli ~label:"fc01-copy" (fc01_spending_src ()) in
  let base = fc01_accept_ctx () in
  List.iter
    (fun purpose ->
      let label = purpose_label purpose in
      let data = context_of_purpose base purpose in
      match purpose with
      | Purpose.Spending -> assert_accept ~label artifact data
      | _ -> assert_reject ~label artifact data)
    known_purposes;
  assert_reject ~label:"fc01 malformed script info" artifact (malformed_ctx base)

let test_locked_fixture_parse_and_compile _ =
  (* The locked fixture now carries the SCRIPT-PURPOSE paragraph and
     TAG SPENDING: parse, validation and compile accept it, and its
     verdicts are the fixture's (see [test_fc01_purpose_matrix]). *)
  let source = locked_fc01_src () in
  let program = parse_ok ~label:"locked" source in
  assert_valid ~label:"locked" program;
  let artifact = compile_cli ~label:"locked" source in
  assert_accept ~label:"locked signed+in-window" artifact (fc01_accept_ctx ());
  assert_reject ~label:"locked unsigned" artifact (fc01_unsigned_ctx ());
  assert_reject ~label:"locked early" artifact (fc01_early_ctx ());
  let base = fc01_accept_ctx () in
  List.iter
    (fun purpose ->
      let label = "locked " ^ purpose_label purpose in
      let data = context_of_purpose base purpose in
      match purpose with
      | Purpose.Spending -> assert_accept ~label artifact data
      | _ -> assert_reject ~label artifact data)
    known_purposes;
  assert_reject ~label:"locked malformed script info" artifact
    (malformed_ctx base)

let test_fc01_matches_ref _ =
  let copy = compile_cli ~label:"fc01-copy" (fc01_spending_src ()) in
  let ref = compile_cli ~label:"ref" (ref_cabol_src ()) in
  let base = fc01_accept_ctx () in
  let verdicts artifact =
    List.map
      (fun purpose -> eval_verdict artifact (context_of_purpose base purpose))
      known_purposes
    @ [ eval_verdict artifact (malformed_ctx base);
        eval_verdict artifact (fc01_unsigned_ctx ());
        eval_verdict artifact (fc01_early_ctx ()) ]
  in
  let verdict_string = function
    | Accept -> "accept"
    | Reject _ -> "reject"
  in
  assert_equal
    ~printer:(fun verdicts ->
      String.concat "," (List.map verdict_string verdicts))
    (verdicts ref) (verdicts copy)

(** The FC01 SPEC fence is inclusive: the claim accepts iff the validity
    lower bound is at least the datum deadline (1000 here). [ref.cabol]
    must accept exactly at the deadline, not only strictly after it. *)
let fc01_ctx_at_lower lower =
  Fx.to_script_context_data ~signatories:[ c01_beneficiary ] ~validity_lower:lower
    (c01_accept_fixture ())

let fc01_unsigned_ctx_at_lower lower =
  Fx.to_script_context_data ~signatories:[] ~validity_lower:lower
    (c01_accept_fixture ())

let test_ref_cabol_deadline_boundary _ =
  let artifact = compile_cli ~label:"ref" (ref_cabol_src ()) in
  assert_reject ~label:"ref before deadline" artifact (fc01_ctx_at_lower 999);
  assert_accept ~label:"ref at deadline" artifact (fc01_ctx_at_lower 1000);
  assert_accept ~label:"ref after deadline" artifact (fc01_accept_ctx ());
  assert_reject ~label:"ref unsigned at deadline" artifact
    (fc01_unsigned_ctx_at_lower 1000)

(* ------------------------------------------------------------------ *)
(* M1 eval tests: CU-201 mint                                         *)
(* ------------------------------------------------------------------ *)

(** The CU-201 fixtures pin their authority UTxO with a 32-byte
    transaction id (64 hex chars, all 0xab) at index 0: a
    UTXO-REFERENCE spelling must decode to 32 bytes (CBL-88). *)
let cu201_txid = String.make 32 '\xab'

let cu201_accept_ctx () =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value [ (policy28, [ ("", 1) ]) ])
    ~input_refs:[ (cu201_txid, 0) ]
    (Fx.Minting
       { currency_symbol = policy28; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

let cu201_spending_ctx () =
  with_script_info (cu201_accept_ctx ()) (script_info_of_purpose Purpose.Spending)

let test_cu201_accept_mint _ =
  let artifact = compile_cli ~label:"cu201" (cu201_mint_src ()) in
  assert_accept ~label:"cu201 mint qty 1" artifact (cu201_accept_ctx ())

let test_cu201_reject_spending _ =
  let artifact = compile_cli ~label:"cu201" (cu201_mint_src ()) in
  assert_reject ~label:"cu201 spending ctx" artifact (cu201_spending_ctx ())

let test_cu201_reject_wrong_qty _ =
  let artifact = compile_cli ~label:"cu201" (cu201_mint_src ()) in
  let qty2 =
    Fx.to_script_context_data
      ~mint:(Fx.data_mint_value [ (policy28, [ ("", 2) ]) ])
      ~input_refs:[ (cu201_txid, 0) ]
      (Fx.Minting
         { currency_symbol = policy28; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  assert_reject ~label:"cu201 mint qty 2" artifact qty2

let cu161_any_src () = read_file "test/fixtures/ep_purpose/cu161_any.cabol"

(* ------------------------------------------------------------------ *)
(* M2: R1 (no purpose, no context)                                    *)
(* ------------------------------------------------------------------ *)

(** R1 always-accept: the decision record's shape with full divisions. *)
let r1_accept_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. ALWAYS-ACCEPT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC 9(2) VALUE 0.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT ALWAYS-ACCEPT.
|}

let r1_signature_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. R1-SIG.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC 9(2) VALUE 0.
PROCEDURE DIVISION.
MAIN.
    VALIDATE SIGNATURE OF WS-X.
    ACCEPT.
END CONTRACT R1-SIG.
|}

let r1_call_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. R1-CALL.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC S9(18) USAGE COMP-5 VALUE 0.
01 WS-H PIC X(56).
PROCEDURE DIVISION.
MAIN.
    CALL "count-tx-inputs-at-script" USING WS-H RETURNING WS-N.
    ACCEPT.
END CONTRACT R1-CALL.
|}

let r1_current_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. R1-CURRENT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-P PIC X(56).
PROCEDURE DIVISION.
MAIN.
    MOVE CURRENT-POLICY-ID TO WS-P.
    ACCEPT.
END CONTRACT R1-CURRENT.
|}

let r1_linkage_field_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. R1-FIELD.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC 9(2) VALUE 0.
PROCEDURE DIVISION.
MAIN.
    MOVE TX-INFO TO WS-X.
    ACCEPT.
END CONTRACT R1-FIELD.
|}

(** Compile must fail with a located error mentioning [needle]. *)
let assert_cli_rejected ~label ~needle source =
  let program = parse_ok ~label source in
  assert_valid ~label program;
  match
    (try Ok (Cabol_cps.Transform.transform_program program)
     with Cabol_cps.Transform_error.Error e ->
       Error (Cabol_cps.Transform_error.to_string e))
  with
  | Ok _ -> assert_failure (label ^ ": expected compile failure, got success")
  | Error message ->
      assert_bool
        (Printf.sprintf "%s: error must mention %s, got: %s" label needle
           message)
        (contains message needle)

let non_constr_arg = U.I (Z.of_int 5)

(* Scope (user decision 2026-11-11): a no-purpose (R1) script is exempt
   from ruling 18's ledger-context checks. It compiles to
   `(lam ctx (con unit ()))` and accepts any argument, so every cell
   below pins accept. *)
let test_r1_matrix _ =
  let artifact = compile_cli ~label:"r1-accept" r1_accept_src in
  let base = spending_base_ctx () in
  List.iter
    (fun purpose ->
      assert_accept ~label:("r1 " ^ purpose_label purpose) artifact
        (context_of_purpose base purpose))
    known_purposes;
  assert_accept ~label:"r1 non-constructor argument" artifact non_constr_arg

let test_r1_reject_ledger_reads _ =
  assert_cli_rejected ~label:"r1-sig" ~needle:"(R1" r1_signature_src;
  assert_cli_rejected ~label:"r1-call" ~needle:"(R1" r1_call_src;
  assert_cli_rejected ~label:"r1-current" ~needle:"(R1" r1_current_src;
  assert_cli_rejected ~label:"r1-field" ~needle:"(R1" r1_linkage_field_src

(* ------------------------------------------------------------------ *)
(* M2: R2 (ANY) — decision-record time lock                           *)
(* ------------------------------------------------------------------ *)

let r2_timelock_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. TIME-LOCK.
SCRIPT-PURPOSE. ANY.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-PARAMS.
   05 UNLOCK-TIME PIC S9(18) USAGE COMP-5 VALUE 1000.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 TIME-RANGE USAGE POSIX-TIME-RANGE.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
      03 FILLER USAGE DATA.
   02 REDEEMER USAGE DATA.
   02 SCRIPT-INFO USAGE DATA.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
MAIN.
    VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
        IS AT OR AFTER UNLOCK-TIME
    ACCEPT.
END CONTRACT TIME-LOCK.
|}

let r2_current_top_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. R2-CURRENT-TOP.
SCRIPT-PURPOSE. ANY.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-P PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
   02 REDEEMER USAGE DATA.
   02 SCRIPT-INFO USAGE DATA.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
MAIN.
    MOVE CURRENT-POLICY-ID TO WS-P.
    ACCEPT.
END CONTRACT R2-CURRENT-TOP.
|}

(** Purpose-specific name inside a MATCHING arm on the script-info
    item: the arm binds the CURRENT-* spelling positionally. *)
let r2_current_arm_src =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. R2-CURRENT-ARM.
SCRIPT-PURPOSE. ANY.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-TAG PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
   02 REDEEMER USAGE DATA.
   02 SCRIPT-INFO USAGE DATA.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
MAIN.
    EVALUATE MATCHING SCRIPT-INFO
       WHEN CONSTR 2 (CURRENT-STAKE-CRED)
          ACCEPT
       WHEN OTHER
          REJECT BECAUSE "NOT REWARDING"
    END-EVALUATE.
END CONTRACT R2-CURRENT-ARM.
|}

let timelock_late base = base

let timelock_early () =
  Fx.to_script_context_data ~signatories:[] ~validity_lower:0
    (c01_accept_fixture ())

let test_r2_timelock_matrix _ =
  let artifact = compile_cli ~label:"time-lock" r2_timelock_src in
  let late = timelock_late (spending_base_ctx ()) in
  let early = timelock_early () in
  List.iter
    (fun purpose ->
      assert_accept ~label:("time-lock late " ^ purpose_label purpose) artifact
        (context_of_purpose late purpose);
      assert_reject ~label:("time-lock early " ^ purpose_label purpose) artifact
        (context_of_purpose early purpose))
    known_purposes

let test_r2_malformed_script_info _ =
  let artifact = compile_cli ~label:"time-lock" r2_timelock_src in
  assert_reject ~label:"time-lock malformed script info" artifact
    (malformed_ctx (spending_base_ctx ()))

let test_r2_current_top_rejected _ =
  assert_cli_rejected ~label:"r2-current-top" ~needle:"ANY" r2_current_top_src

let test_r2_current_arm _ =
  let artifact = compile_cli ~label:"r2-arm" r2_current_arm_src in
  let base = spending_base_ctx () in
  List.iter
    (fun purpose ->
      let label = purpose_label purpose in
      let data = context_of_purpose base purpose in
      match purpose with
      | Purpose.Rewarding -> assert_accept ~label artifact data
      | _ -> assert_reject ~label artifact data)
    known_purposes

(* ------------------------------------------------------------------ *)
(* M2: CU-161 as ANY                                                  *)
(* ------------------------------------------------------------------ *)

let with_redeemer redeemer (ctx : U.data) =
  match ctx with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      (U.Constr (tag, [ txinfo; redeemer; script_info ]) : U.data)
  | _ -> assert_failure "not a ScriptContext Constr"

let with_withdrawals pairs (ctx : U.data) =
  match ctx with
  | U.Constr (tag, [ U.Constr (ttag, fields); redeemer; script_info ]) ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.wdrl then U.Map pairs else field)
          fields
      in
      (U.Constr (tag, [ (U.Constr (ttag, fields) : U.data); redeemer; script_info ]) :
       U.data)
  | _ -> assert_failure "not a ScriptContext Constr"

let transfer_redeemer =
  (U.Constr (Z.zero, [ U.Constr (Z.zero, []); U.I Z.zero ]) : U.data)

let cu161_base_ctx () =
  spending_base_ctx ()
  |> with_redeemer transfer_redeemer
  |> with_withdrawals [ (pubkey_credential "w-cred", U.I Z.one) ]

let test_cu161_compiles _ =
  assert_valid ~label:"cu161" (parse_ok ~label:"cu161" (cu161_any_src ()));
  ignore (compile_cli ~label:"cu161" (cu161_any_src ()))

let test_cu161_transfer_act _ =
  let artifact = compile_cli ~label:"cu161" (cu161_any_src ()) in
  let base = cu161_base_ctx () in
  List.iter
    (fun purpose ->
      let label = "cu161 transfer " ^ purpose_label purpose in
      let data = context_of_purpose base purpose in
      match purpose with
      | Purpose.Rewarding -> assert_accept ~label artifact data
      | _ -> assert_reject ~label artifact data)
    known_purposes

(* ------------------------------------------------------------------ *)
(* M3: migrated corpus verdicts (CU-167/166/162/115)                  *)
(* ------------------------------------------------------------------ *)

let cu115_src () =
  read_file
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.cabol"

let cu162_src () =
  read_file
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.cabol"

let cu166_src () =
  read_file
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.cabol"

let cu167_src () =
  read_file
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.cabol"

(** Deployment sidecars for the three M3 fixtures declaring
    SCRIPT-PARAMETERS (CBL-41). Compiling without them emits the
    curried audit form, so the evaluated artifact would bind the
    ScriptContext to the first parameter binder and never run. *)
let cu115_params_path =
  "examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.params.json"

let cu162_params_path =
  "examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.params.json"

let cu167_params_path =
  "examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.params.json"

let with_txinfo_field idx (value : U.data) (ctx : U.data) =
  match ctx with
  | U.Constr (tag, [ U.Constr (ttag, fields); redeemer; script_info ]) ->
      let fields = List.mapi (fun i f -> if i = idx then value else f) fields in
      (U.Constr (tag, [ (U.Constr (ttag, fields) : U.data); redeemer; script_info ]) :
       U.data)
  | _ -> assert_failure "not a ScriptContext Constr"

let tx_out_ref = (U.Constr (Z.zero, [ U.B (Bytes.make 32 '\000'); U.I Z.zero ]) : U.data)

let tx_out ~address ~value ~datum =
  (U.Constr
    (Z.zero,
     [ address;
       value;
       datum;
       U.Constr (Z.one, []) ]) : U.data)

let tx_in_info tx_out = (U.Constr (Z.zero, [ tx_out_ref; tx_out ]) : U.data)

let pubkey_address pkh =
  (U.Constr
    (Z.zero, [ U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ]); U.Constr (Z.one, []) ]) : U.data)

let test_m3_cu167_voting _ =
  let artifact =
    compile_cli ~label:"cu167" ~params_path:cu167_params_path (cu167_src ())
  in
  let base = spending_base_ctx () in
  assert_reject ~label:"cu167 spending" artifact
    (context_of_purpose base Purpose.Spending);
  (* The committee policy/name are the sidecar SCRIPT-PARAMETERS values
     (CS-DATA = 28 bytes 0xcc, TN-DATA = "NFT": sidecar CBOR 434e4654 is
     a 3-byte bytestring). Spend exactly one such NFT and the body
     accepts. *)
  let nft_value =
    U.Map
      [ ( U.B (Bytes.make 28 '\xcc'),
          U.Map [ (U.B (Bytes.of_string "NFT"), U.I Z.one) ] ) ]
  in
  let nft_input =
    tx_in_info
      (tx_out ~address:(pubkey_address "voter-pkh") ~value:nft_value
         ~datum:((U.Constr (Z.zero, []) : U.data)))
  in
  let voting_accept =
    base
    |> with_txinfo_field P.TxInfo.inputs (U.DataList [ nft_input ])
    |> fun ctx -> context_of_purpose ctx Purpose.Voting
  in
  assert_accept ~label:"cu167 voting" artifact voting_accept;
  (* Without the NFT the body rejects. *)
  assert_reject ~label:"cu167 voting no-nft" artifact
    (context_of_purpose base Purpose.Voting)

let test_m3_cu166_certifying _ =
  let artifact = compile_cli ~label:"cu166" (cu166_src ()) in
  let base = spending_base_ctx () in
  assert_reject ~label:"cu166 spending" artifact
    (context_of_purpose base Purpose.Spending);
  (* TxCertRegStaking with a two-field certificate: the register arm
     accepts unconditionally. *)
  let reg_cert =
    (U.Constr
      (Z.of_int P.ScriptInfo.certifying_tag,
       [ U.I Z.zero;
         U.Constr (Z.zero, [ pubkey_credential "reg-cred"; U.I Z.zero ]) ]) : U.data)
  in
  assert_accept ~label:"cu166 certifying" artifact
    (with_script_info base reg_cert)

let test_m3_cu162_proposing _ =
  let artifact =
    compile_cli ~label:"cu162" ~params_path:cu162_params_path (cu162_src ())
  in
  let base = spending_base_ctx () in
  assert_reject ~label:"cu162 spending" artifact
    (context_of_purpose base Purpose.Spending);
  (* TreasuryWithdrawals governance action: the arm accepts. The
     return address is a pubkey Credential (Constr 0 [bytes]): a bare
     bytestring there is not ledger-buildable and the purpose gate
     rejects it. The program ignores the return address, so the
     verdict is unchanged. *)
  let gov_action = (U.Constr (Z.of_int 2, [ U.Map []; U.B (Bytes.of_string "t") ]) : U.data) in
  let proposal =
    (U.Constr
      (Z.zero,
       [ U.I Z.zero;
         U.Constr (Z.zero, [ U.B (Bytes.of_string "a") ]);
         gov_action ]) : U.data)
  in
  let script_info =
    (U.Constr (Z.of_int P.ScriptInfo.proposing_tag, [ U.I Z.zero; proposal ]) : U.data)
  in
  assert_accept ~label:"cu162 proposing" artifact
    (with_script_info base script_info)

let test_m3_cu115_rewarding _ =
  let artifact =
    compile_cli ~label:"cu115" ~params_path:cu115_params_path (cu115_src ())
  in
  (* The V3 rewarding payload IS the credential (Constr 0|1 [bytes]):
     the own hash is its field 0 (one unwrap, arm-agnostic). With an
     empty census nothing moves, so the mint invariant holds at zero
     (the body still requires the own-policy mint entry, carrying
     uADA quantity 0, and the auth NFT at the reference input); the
     fee datum carries zero minimums and no percentage, so the fee
     gate skips the payout and the entry accepts. A doubly-wrapped
     value is not ledger-buildable and the purpose gate rejects it. *)
  let own_hash = Bytes.make 28 'o' in
  let wrong_hash = Bytes.make 28 'w' in
  let staking_cred = (U.Constr (Z.zero, [ U.B own_hash ]) : U.data)
  in
  let fee_datum =
    (U.Constr
      (Z.of_int 5,
       [ U.I Z.zero;
         U.Constr (Z.of_int 6, []);
         U.I Z.zero;
         U.Constr (Z.of_int 6, []);
         U.B (Bytes.of_string "treasury");
         U.B (Bytes.of_string "datum") ]) : U.data)
  in
  let auth_address =
    (U.Constr
      (Z.zero,
       [ U.Constr (Z.one, [ U.B Bytes.empty ]); U.Constr (Z.one, []) ]) : U.data)
  in
  (* The auth NFT is the sidecar AUTH-NFT-POLICY value (28 bytes 0x44)
     at the empty token name; the body requires a positive quantity. *)
  let auth_value =
    U.Map
      [ ( U.B (Bytes.make 28 'D'),
          U.Map [ (U.B Bytes.empty, U.I Z.one) ] ) ]
  in
  let auth_input =
    tx_in_info
      (tx_out ~address:auth_address ~value:auth_value
         ~datum:((U.Constr (Z.of_int 2, [ fee_datum ]) : U.data)))
  in
  let base =
    spending_base_ctx ()
    |> with_redeemer ((U.Constr (Z.of_int 2, [ U.I Z.zero; U.I Z.zero ]) : U.data))
    |> with_txinfo_field P.TxInfo.reference_inputs (U.DataList [ auth_input ])
    |> with_txinfo_field P.TxInfo.mint
         (U.Map
            [ ( U.B own_hash,
                U.Map [ (U.B (Bytes.of_string "uADA"), U.I Z.zero) ] ) ])
  in
  assert_reject ~label:"cu115 spending" artifact
    (context_of_purpose base Purpose.Spending);
  let rewarding_info =
    (U.Constr (Z.of_int P.ScriptInfo.rewarding_tag, [ staking_cred ]) : U.data)
  in
  assert_accept ~label:"cu115 rewarding" artifact
    (with_script_info base rewarding_info);
  (* Ledger-shaped nonzero census at the own script credential: 5
     lovelace locked, nothing unlocked, exactly 5 uADA minted under
     the own hash — the valid withdraw/mint-equality case accepts. *)
  let script_address hash =
    (U.Constr
      (Z.zero, [ U.Constr (Z.one, [ U.B hash ]); U.Constr (Z.one, []) ]) : U.data)
  in
  let ada_value lovelace =
    U.Map
      [ (U.B Bytes.empty, U.Map [ (U.B Bytes.empty, U.I (Z.of_int lovelace)) ]) ]
  in
  let mint_value policy name qty =
    U.Map
      [ ( U.B policy,
          U.Map [ (U.B (Bytes.of_string name), U.I (Z.of_int qty)) ] ) ]
  in
  let no_datum = (U.Constr (Z.zero, []) : U.data) in
  let locked_out =
    tx_out ~address:(script_address own_hash) ~value:(ada_value 5)
      ~datum:no_datum
  in
  let funded_base =
    base
    |> with_txinfo_field P.TxInfo.outputs (U.DataList [ locked_out ])
    |> with_txinfo_field P.TxInfo.mint (mint_value own_hash "uADA" 5)
  in
  assert_accept ~label:"cu115 rewarding mint-equality" artifact
    (with_script_info funded_base rewarding_info);
  (* Unequal quantity: the same census with only 3 uADA minted rejects. *)
  let short_base =
    with_txinfo_field P.TxInfo.mint (mint_value own_hash "uADA" 3) funded_base
  in
  assert_reject ~label:"cu115 rewarding unequal-mint" artifact
    (with_script_info short_base rewarding_info);
  (* Wrong own hash: the payload names a credential whose census (5
     lovelace unlocked at it, nothing locked, no mint) does not
     balance, so the mint-equality leg rejects. *)
  let wrong_cred = (U.Constr (Z.zero, [ U.B wrong_hash ]) : U.data) in
  let wrong_info =
    (U.Constr (Z.of_int P.ScriptInfo.rewarding_tag, [ wrong_cred ]) : U.data)
  in
  let unlocked_in =
    tx_in_info
      (tx_out ~address:(script_address wrong_hash) ~value:(ada_value 5)
         ~datum:no_datum)
  in
  let wrong_base =
    base |> with_txinfo_field P.TxInfo.inputs (U.DataList [ unlocked_in ])
  in
  assert_reject ~label:"cu115 rewarding wrong-hash" artifact
    (with_script_info wrong_base wrong_info)





(* ------------------------------------------------------------------ *)
(* M4: LINKAGE schema walker                                    *)
(* ------------------------------------------------------------------ *)

let cu201_symbol_src () = read_file "test/fixtures/ep_purpose/cu201_symbol.cabol"

(** Spending script info with a proper TxOutRef but no datum. *)
let fc01_no_datum_ctx () =
  match spending_base_ctx () with
  | U.Constr (tag, [ txinfo; redeemer; U.Constr (stag, [ ref_; _ ]) ]) ->
      (U.Constr
         (tag, [ txinfo; redeemer; (U.Constr (stag, [ ref_; (U.Constr (Z.one, []) : U.data) ]) : U.data) ]) :
       U.data)
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

(** Spending script info whose datum carries the real payload
    fields under the wrong constructor index (5, not the declared
    TAG 0): a body that ran would accept, so only the walker's tag
    check rejects. *)
let fc01_wrong_datum_tag_ctx () =
  match spending_base_ctx () with
  | U.Constr
      ( tag,
        [ txinfo;
          redeemer;
          U.Constr
            ( stag,
              [ ref_;
                U.Constr (_, [ U.Constr (_, real_fields) ]) ] ) ] ) ->
      let wrong_datum =
        (U.Constr (Z.zero, [ U.Constr (Z.of_int 5, real_fields) ]) : U.data)
      in
      (U.Constr (tag, [ txinfo; redeemer; (U.Constr (stag, [ ref_; wrong_datum ]) : U.data) ]) :
       U.data)
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let replace_all text from_ to_ =
  let n = String.length from_ in
  let b = Buffer.create (String.length text) in
  let rec loop index =
    if index + n <= String.length text && String.sub text index n = from_ then (
      Buffer.add_string b to_;
      loop (index + n))
    else if index < String.length text then (
      Buffer.add_char b text.[index];
      loop (index + 1))
  in
  loop 0;
  Buffer.contents b

(** Eval_reference reports every failure as "error term", so the ELSE
    message itself is not observable here (it is shown through pluc
    in the report). What proves ELSE-reach: the fixture rejects a
    dataless context, while the same source with an accepting ELSE
    accepts it — a preamble reject would reject both. *)
let test_m4_fc01_no_datum_reaches_else _ =
  let artifact = compile_cli ~label:"fc01-copy" (fc01_spending_src ()) in
  assert_reject ~label:"fc01 no datum" artifact (fc01_no_datum_ctx ());
  let inverted_src =
    replace_all (fc01_spending_src ())
      "REJECT BECAUSE \"SPENDING DATUM IS REQUIRED\"" "ACCEPT"
  in
  let inverted = compile_cli ~label:"fc01-inverted" inverted_src in
  assert_accept ~label:"fc01 no datum inverted ELSE" inverted
    (fc01_no_datum_ctx ())

let test_m4_fc01_wrong_datum_tag_rejects _ =
  let artifact = compile_cli ~label:"fc01-copy" (fc01_spending_src ()) in
  assert_reject ~label:"fc01 wrong datum tag" artifact
    (fc01_wrong_datum_tag_ctx ())

let test_m4_cu201_symbol_twin _ =
  let twin = compile_cli ~label:"cu201-symbol" (cu201_symbol_src ()) in
  let orig = compile_cli ~label:"cu201" (cu201_mint_src ()) in
  let qty2 =
    Fx.to_script_context_data
      ~mint:(Fx.data_mint_value [ (policy28, [ ("", 2) ]) ])
      ~input_refs:[ (cu201_txid, 0) ]
      (Fx.Minting
         { currency_symbol = policy28; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  let contexts =
    [ cu201_accept_ctx (); cu201_spending_ctx (); qty2 ]
  in
  let verdict_string = function
    | Accept -> "accept"
    | Reject _ -> "reject"
  in
  assert_equal
    ~printer:(fun verdicts ->
      String.concat "," (List.map verdict_string verdicts))
    (List.map (eval_verdict orig) contexts)
    (List.map (eval_verdict twin) contexts)

(** C-2: an older-text (untagged) non-spending program that reads its
    declared payload must still bind it. The cu201 symbol twin with the
    purpose tag removed takes the untagged route; it must give the
    tagged verdicts. *)
let test_c2_untagged_payload_read _ =
  let src =
    replace_all (cu201_symbol_src ()) "USAGE DATA TAG MINTING." "USAGE DATA."
  in
  assert_bool "untagged variant differs from the tagged text"
    (src <> cu201_symbol_src ());
  let untagged = compile_cli ~label:"cu201-untagged" src in
  let orig = compile_cli ~label:"cu201" (cu201_mint_src ()) in
  let qty2 =
    Fx.to_script_context_data
      ~mint:(Fx.data_mint_value [ (policy28, [ ("", 2) ]) ])
      ~input_refs:[ (cu201_txid, 0) ]
      (Fx.Minting
         { currency_symbol = policy28; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  assert_accept ~label:"c2 untagged accept" untagged (cu201_accept_ctx ());
  List.iter
    (fun (label, ctx) ->
      assert_reject ~label:("c2 untagged " ^ label) untagged ctx;
      assert_reject ~label:("c2 tagged " ^ label) orig ctx)
    [ ("spending", cu201_spending_ctx ()); ("qty2", qty2) ]

(* ------------------------------------------------------------------ *)
(* C-1: qualified reads of script-info descendants                    *)
(* ------------------------------------------------------------------ *)

(** The fixture's declarations with a one-test procedure. *)
let fc01_with_procedure procedure =
  let src = fc01_spending_src () in
  let marker = "       PROCEDURE DIVISION USING SCRIPT-CONTEXT." in
  let n = String.length marker in
  let rec find i =
    if String.sub src i n = marker then i else find (i + 1)
  in
  String.sub src 0 (find 0)
  ^ marker ^ "\n       CLAIM.\n" ^ procedure
  ^ "\n       END CONTRACT FAMILY-VESTING-CLAIM.\n"

let compare_proc ~name ~literal =
  Printf.sprintf
    "           IF %s IS NOT EQUAL TO %s\n\
    \               REJECT BECAUSE \"NO MATCH\"\n\
    \           END-IF.\n           ACCEPT." name literal

(** The fixture context carries TxOutRef (b"c01tx", 0). *)
let txid_match = "X\"6330317478\""
let txid_other = "X\"6330317479\""

let qualified_forms leaf =
  [ leaf;
    leaf ^ " OF SPENDING-REF";
    leaf ^ " OF SPENDING-INFO";
    leaf ^ " OF SPENDING-REF OF SPENDING-INFO";
    leaf ^ " OF SCRIPT-CONTEXT";
    leaf ^ " OF SPENDING-INFO OF SCRIPT-CONTEXT";
    leaf ^ " OF SPENDING-REF OF SPENDING-INFO OF SCRIPT-CONTEXT" ]

let test_c1_qualified_leaf_reads _ =
  let ctx = spending_base_ctx () in
  List.iter
    (fun (leaf, good, bad) ->
      List.iter
        (fun form ->
          let accepts =
            compile_cli ~label:form
              (fc01_with_procedure (compare_proc ~name:form ~literal:good))
          in
          let rejects =
            compile_cli ~label:(form ^ " (no match)")
              (fc01_with_procedure (compare_proc ~name:form ~literal:bad))
          in
          assert_accept ~label:(form ^ " matches") accepts ctx;
          assert_reject ~label:(form ^ " does not match") rejects ctx)
        (qualified_forms leaf))
    [ ("TX-ID", txid_match, txid_other); ("TX-INDEX", "0", "1") ]

let test_c1_unresolved_qualification_is_error _ =
  List.iter
    (fun form ->
      assert_cli_rejected ~label:form ~needle:"Field not found in linkage records"
        (fc01_with_procedure
           (compare_proc ~name:form ~literal:txid_match)))
    [ "TX-ID OF VESTING-DATUM";
      "TX-ID OF TX-INFO";
      "TX-ID OF TX-INFO OF SCRIPT-CONTEXT";
      "TX-ID OF SPENDING-REF OF VESTING-DATUM" ]

(** C-4: Nothing is exactly [Constr 1 []]. *)
let test_c4_malformed_nothing_rejects _ =
  let fc01 = compile_cli ~label:"fc01-copy" (fc01_spending_src ()) in
  let inverted =
    compile_cli ~label:"fc01-inverted"
      (replace_all (fc01_spending_src ())
         "REJECT BECAUSE \"SPENDING DATUM IS REQUIRED\"" "ACCEPT")
  in
  let base = spending_base_ctx () in
  let with_maybe maybe =
    match base with
    | U.Constr (tag, [ txinfo; redeemer; U.Constr (stag, [ ref_; _ ]) ]) ->
        (U.Constr (tag, [ txinfo; redeemer; (U.Constr (stag, [ ref_; maybe ]) : U.data) ]) :
         U.data)
    | _ -> assert_failure "spending fixture is not a ScriptContext Constr"
  in
  (* Well-formed Nothing reaches the ELSE branch: the inverted ELSE
     accepts, the fixture rejects. *)
  assert_accept ~label:"nothing, ELSE accepts" inverted
    (with_maybe ((U.Constr (Z.one, []) : U.data)));
  assert_reject ~label:"nothing, ELSE rejects" fc01
    (with_maybe ((U.Constr (Z.one, []) : U.data)));
  (* Malformed Nothing (a field on Constr 1) rejects before the
     procedure, so even the accepting ELSE cannot run. *)
  assert_reject ~label:"nothing+1" inverted
    (with_maybe ((U.Constr (Z.one, [ U.I Z.zero ]) : U.data)));
  assert_reject ~label:"nothing+2" inverted
    (with_maybe ((U.Constr (Z.one, [ U.I Z.zero; U.I Z.zero ]) : U.data)));
  assert_accept ~label:"just still accepted" fc01 base

(* ------------------------------------------------------------------ *)
(* C-3: children state the exact arity; child i is field i            *)
(* ------------------------------------------------------------------ *)

(** The fixture with its SPENDING-INFO children and procedure replaced. *)
let fc01_with_spending_block ~children ~procedure =
  let src = fc01_spending_src () in
  let find needle =
    let n = String.length needle in
    let rec go i = if String.sub src i n = needle then i else go (i + 1) in
    go 0
  in
  let head = String.sub src 0 (find "          02 SPENDING-INFO") in
  head ^ "          02 SPENDING-INFO     USAGE DATA TAG SPENDING.\n" ^ children
  ^ "       PROCEDURE DIVISION USING SCRIPT-CONTEXT.\n       CLAIM.\n"
  ^ procedure ^ "\n       END CONTRACT FAMILY-VESTING-CLAIM.\n"

let ref_child =
  "             03 SPENDING-REF   USAGE DATA TAG 0.\n"
let datum_child =
  "             03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.\n\
  \                04 BENEFICIARY\n\
  \                   PIC X(28) USAGE PAYMENT-KEY-HASH.\n\
  \                04 DEADLINE    USAGE POSIX-TIME.\n"
let filler_child = "             03 FILLER         USAGE DATA.\n"

let purp006_message ~label program =
  match
    List.filter
      (fun (e : Cabol_validation.Validator.validation_error) ->
        e.code = "PURP006")
      (validation_errors program)
  with
  | [ e ] -> e.message
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected one PURP006, got %d" label
           (List.length other))

let test_c3_child_count_is_arity _ =
  let accept_proc = "           ACCEPT." in
  let check ?(group = "SPENDING-INFO") ~label ~needed_text source =
    let program = parse_ok ~label source in
    let message = purp006_message ~label program in
    List.iter
      (fun needle ->
        assert_bool
          (Printf.sprintf "%s: message must contain %S, got: %s" label needle
             message)
          (contains message needle))
      [ group; needed_text; "FILLER USAGE DATA." ]
  in
  (* A lone child, three children: not the two spending fields. *)
  check ~label:"lone child" ~needed_text:"declares 1 child"
    (fc01_with_spending_block ~children:ref_child ~procedure:accept_proc);
  check ~label:"three children" ~needed_text:"declares 3 child"
    (fc01_with_spending_block
       ~children:(ref_child ^ datum_child ^ filler_child)
       ~procedure:accept_proc);
  (* Minting has one field: two children are refused, one is legal. *)
  let symbol = cu201_symbol_src () in
  let two =
    replace_all symbol "             03 POLICY-SYMBOL  USAGE DATA.\n"
      "             03 POLICY-SYMBOL  USAGE DATA.\n\
      \             03 FILLER         USAGE DATA.\n"
  in
  assert_bool "two-child minting differs from source" (two <> symbol);
  check ~group:"MINTING-INFO" ~label:"minting two children" ~needed_text:"has 1 fields" two;
  assert_valid ~label:"minting one child" (parse_ok ~label:"cu201" symbol);
  (* A tagged group with no children stays legal. *)
  assert_valid ~label:"no children"
    (parse_ok ~label:"no-children"
       (fc01_with_spending_block ~children:"" ~procedure:accept_proc));
  (* Two children, FILLER included, are legal. *)
  assert_valid ~label:"filler pair"
    (parse_ok ~label:"filler-pair"
       (fc01_with_spending_block ~children:(ref_child ^ filler_child)
          ~procedure:accept_proc));
  (* The locked fixture still parses. *)
  ignore (parse_ok ~label:"locked" (locked_fc01_src ()))

let test_c3_child_i_is_field_i _ =
  let base = spending_base_ctx () in
  let with_ref f = match base with
    | U.Constr (t, [ a; b; U.Constr (st, [ r; m ]) ]) ->
        (U.Constr (t, [ a; b; (U.Constr (st, [ f r; m ]) : U.data) ]) : U.data)
    | _ -> assert_failure "spending fixture is not a ScriptContext Constr"
  in
  let with_maybe m = match base with
    | U.Constr (t, [ a; b; U.Constr (st, [ r; _ ]) ]) ->
        (U.Constr (t, [ a; b; (U.Constr (st, [ r; m ]) : U.data) ]) : U.data)
    | _ -> assert_failure "spending fixture is not a ScriptContext Constr"
  in
  let retag n (d : U.data) =
    match d with
    | U.Constr (_, fields) -> (U.Constr (Z.of_int n, fields) : U.data)
    | other -> other
  in
  (* [SPENDING-REF TAG 0, FILLER]: position 0 is checked, position 1
     (the datum) is only required to be present. *)
  let ref_first =
    compile_cli ~label:"ref-first"
      (fc01_with_spending_block ~children:(ref_child ^ filler_child)
         ~procedure:"           ACCEPT.")
  in
  assert_accept ~label:"ref-first, good ref" ref_first base;
  assert_reject ~label:"ref-first, ref tag 1" ref_first
    (with_ref (retag 1));
  assert_accept ~label:"ref-first, datum Nothing is only a filler" ref_first
    (with_maybe ((U.Constr (Z.one, []) : U.data)));
  (* [FILLER, VESTING-DATUM]: the datum is field 1. *)
  let datum_second =
    compile_cli ~label:"datum-second"
      (fc01_with_spending_block ~children:(filler_child ^ datum_child)
         ~procedure:
           "           IF VESTING-DATUM IS NOT OMITTED\n\
           \               ACCEPT\n\
           \           ELSE\n\
           \               REJECT BECAUSE \"NO DATUM\"\n\
           \           END-IF.")
  in
  assert_accept ~label:"datum-second, just" datum_second base;
  assert_reject ~label:"datum-second, nothing" datum_second
    (with_maybe ((U.Constr (Z.one, []) : U.data)));
  (* The ref position is a filler here: the program ignores its content,
     so a different but well-formed ref still passes. The shape itself
     (Constr 0 [txid bytes; index]) is enforced by the purpose gate now:
     a tag-1 ref rejects there, so content (not shape) is what stays
     unchecked. *)
  assert_accept ~label:"datum-second, ref content unchecked" datum_second
    (with_ref (fun _ ->
         (U.Constr (Z.zero, [ U.B (Bytes.of_string "other-tx"); U.I (Z.of_int 7) ]) : U.data)))

(** C-5: with no purpose there is no context, so the raw argument
    [ctx] and the preamble's [v3...] names are not readable unless the
    program declares an item of that name. *)
let r1_raw_read_src name =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. R1-RAW.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC S9(18) USAGE COMP-5 VALUE 0.
PROCEDURE DIVISION.
MAIN.
    CALL "data-constr-tag" USING %s RETURNING WS-N.
    IF WS-N IS EQUAL TO 0
        ACCEPT
    ELSE
        REJECT BECAUSE "NOT ZERO"
    END-IF.
END CONTRACT R1-RAW.
|}
    name

let test_c5_r1_raw_argument_unreadable _ =
  List.iter
    (fun name ->
      assert_cli_rejected ~label:("r1 raw " ^ name) ~needle:"(R1"
        (r1_raw_read_src name))
    [ "ctx"; "CTX"; "v3txInfo"; "V3TXINFO"; "v3redeemer"; "v3datum";
      "v3_scriptInfo" ]

let test_c5_r1_declared_item_is_readable _ =
  (* A declared item owns its name even when it spells [ctx]. *)
  let src =
    replace_all (r1_raw_read_src "WS-N")
      "01 WS-N PIC S9(18) USAGE COMP-5 VALUE 0."
      "01 WS-N PIC S9(18) USAGE COMP-5 VALUE 0.\n\
       01 CTX PIC S9(18) USAGE COMP-5 VALUE 0."
  in
  let src = replace_all src "USING WS-N" "USING CTX" in
  ignore (compile_cli ~label:"r1 declared ctx" src)

let suite =
  "EP-CABOL purpose"
  >::: [ "r1-shape-valid" >:: test_r1_shape_valid;
         "context-no-paragraph-rejected" >:: test_context_no_paragraph_rejected;
         "locked-parse-and-compile" >:: test_locked_fixture_parse_and_compile;
         "numeric-tag-refused" >:: test_numeric_tag_refused;
         "mismatch-tag-refused" >:: test_mismatch_tag_refused;
         "bad-using-refused" >:: test_bad_using_refused;
         "fc01-copy-valid" >:: test_fc01_copy_valid;
         "ref-cabol-valid" >:: test_ref_cabol_valid;
         "midnight-paragraph-refused" >:: test_midnight_paragraph_still_refused;
         "any-paragraph-parses" >:: test_any_paragraph_parses;
         "fc01-accept" >:: test_fc01_accept;
         "fc01-reject-unsigned-early" >:: test_fc01_reject_unsigned_early;
         "fc01-purpose-matrix" >:: test_fc01_purpose_matrix;
         "fc01-matches-ref" >:: test_fc01_matches_ref;
         "ref-deadline-boundary" >:: test_ref_cabol_deadline_boundary;
         "cu201-accept-mint" >:: test_cu201_accept_mint;
         "cu201-reject-spending" >:: test_cu201_reject_spending;
         "cu201-reject-wrong-qty" >:: test_cu201_reject_wrong_qty;
         "r1-matrix" >:: test_r1_matrix;
         "r1-reject-ledger-reads" >:: test_r1_reject_ledger_reads;
         "r2-timelock-matrix" >:: test_r2_timelock_matrix;
         "r2-malformed-script-info" >:: test_r2_malformed_script_info;
         "r2-current-top-rejected" >:: test_r2_current_top_rejected;
         "r2-current-arm" >:: test_r2_current_arm;
         "cu161-compiles" >:: test_cu161_compiles;
         "cu161-transfer-act" >:: test_cu161_transfer_act;
         "m3-cu167-voting" >:: test_m3_cu167_voting;
         "m3-cu166-certifying" >:: test_m3_cu166_certifying;
         "m3-cu162-proposing" >:: test_m3_cu162_proposing;
         "m3-cu115-rewarding" >:: test_m3_cu115_rewarding;
         "m4-fc01-no-datum-reaches-else" >:: test_m4_fc01_no_datum_reaches_else;
         "m4-fc01-wrong-datum-tag-rejects" >:: test_m4_fc01_wrong_datum_tag_rejects;
         "m4-cu201-symbol-twin" >:: test_m4_cu201_symbol_twin;
         "c2-untagged-payload-read" >:: test_c2_untagged_payload_read;
         "c3-child-count-is-arity" >:: test_c3_child_count_is_arity;
         "c3-child-i-is-field-i" >:: test_c3_child_i_is_field_i;
         "c5-r1-raw-argument-unreadable" >:: test_c5_r1_raw_argument_unreadable;
         "c5-r1-declared-item-readable" >:: test_c5_r1_declared_item_is_readable;
         "c4-malformed-nothing" >:: test_c4_malformed_nothing_rejects;
         "c1-qualified-leaf-reads" >:: test_c1_qualified_leaf_reads;
         "c1-unresolved-qualification" >::
           test_c1_unresolved_qualification_is_error ]

let () = run_test_tt_main suite
