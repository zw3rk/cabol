(** WO-J (karda frontend lane) defect-remediation regressions — packet
    lode/DEFECT-REMEDIATION-PACKET-2026-09-27.md §WO-J, DEF-J-01..J-09.

    Each test pins the fixed behavior at the nearest reachable seam:
    - J-01/J-02 through the public vector parser and the compiled UPLC bytes;
    - J-03 through the private narrowing_impl / script_argument_impl CMIs
      (the test_ox_single_route_internal include pattern);
    - J-04 through the shipped CLI binary;
    - J-05 through the exported Constr_dispatch.build_fragment;
    - J-06 through the exported fixture_data precondition;
    - J-07 through Reference.eval_checked_expr axis-cardinality behavior;
    - J-08 through the exported Audit_plan checked-expression text;
    - J-09 through the exported Fc05_residual.checked_bound seam. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module S = Karda.Syntax
module T = Karda.Typed
module R = Reference
module Types = Cabol_kernel.Types
module F = Cabol_backend.Residual_sc_fragment
module Uplc_pp = Cabol_uplc.Uplc_pp

let contains ~(sub : string) (text : string) : bool =
  let rec find index =
    index + String.length sub <= String.length text
    && (String.sub text index (String.length sub) = sub || find (index + 1))
  in
  find 0

let quote_option = function
  | None -> "none"
  | Some value -> "\"" ^ value ^ "\""

(** {1 J-01 — escape-aware comment stripping} *)

let test_j01_escape_aware_comment_strip _ =
  let parse line =
    match Surface.parse_vector_sc_legs (line ^ "\n") with
    | Error message -> Error message
    | Ok legs -> Ok legs.Surface.redeemer_message
  in
  (* An escaped quote inside the message must not swallow the comment
     marker's surroundings: the message parses and the comment is gone. *)
  (match parse "REDEEMER-IS \"a\\\"b\" % note" with
   | Error message ->
       assert_failure ("J-01: escaped quote + comment must parse: " ^ message)
   | Ok message ->
       assert_equal ~msg:"J-01: message before a comment survives"
         ~printer:quote_option (Some "a\"b") message);
  (* An escaped backslash must not let a later [%] cut the string open. *)
  (match parse "REDEEMER-IS \"a\\\\\" % x" with
   | Error message ->
       assert_failure ("J-01: escaped backslash + comment must parse: " ^ message)
   | Ok message ->
       assert_equal ~msg:"J-01: escaped backslash keeps the message intact"
         ~printer:quote_option (Some "a\\") message);
  (* The marker rules themselves are unchanged: a bare [%] inside a quoted
     value is still content (the pre-existing W5/R5 pin). *)
  (match parse "REDEEMER-IS \"50% off\"" with
   | Error message ->
       assert_failure ("J-01: quoted % must stay content: " ^ message)
   | Ok message ->
       assert_equal ~msg:"J-01: % inside the message is content"
         ~printer:quote_option (Some "50% off") message)

let compile_message (src : string) : (Compile.compile_outcome, string) result =
  match (try Ok (Surface.compile_auto src) with Invalid_argument m -> Error m) with
  | Error msg -> Error msg
  | Ok out ->
      if Diagnostic.has_error out.diagnostics then
        Error
          (String.concat "\n"
             (List.map Diagnostic.to_string out.diagnostics))
      else Ok out

let assert_message_bytes label src expected_bytes =
  match compile_message (src ^ "ASSERT \"ben\" IN SIGNERS\n") with
  | Error msg -> assert_failure (label ^ ": must compile: " ^ msg)
  | Ok outcome -> (
      match outcome.artifacts with
      | None -> assert_failure (label ^ ": expected artifacts")
      | Some artifact ->
          let needle =
            "#" ^ Uplc_pp.hex_of_bytes (Bytes.of_string expected_bytes)
          in
          assert_bool
            (label ^ ": canonical message bytes must be baked into the UPLC, expected "
           ^ needle)
            (contains ~sub:needle artifact.uplc_text))

let test_j01_compile_escaped_message_with_comment _ =
  assert_message_bytes "J-01" "REDEEMER-IS \"a\\\"b\" % note\n" "a\"b"

(** {1 J-02 — REDEEMER-IS records canonical bytes} *)

let test_j02_redeemer_is_unescaped_bytes _ =
  (* The vector route must record the same bytes as the canonical lexer:
     a backslash-quote pair is one quote byte, a double backslash is one
     backslash byte. *)
  (match Surface.parse_vector_sc_legs "REDEEMER-IS \"a\\\"b\"\n" with
   | Error message ->
       assert_failure ("J-02: escaped quote must parse: " ^ message)
   | Ok legs ->
       assert_equal ~msg:"J-02: \\\" records one quote byte"
         ~printer:quote_option (Some "a\"b") legs.Surface.redeemer_message);
  (match Surface.parse_vector_sc_legs "REDEEMER-IS \"a\\\\b\"\n" with
   | Error message ->
       assert_failure ("J-02: escaped backslash must parse: " ^ message)
   | Ok legs ->
       assert_equal ~msg:"J-02: \\\\ records one backslash byte"
         ~printer:quote_option (Some "a\\b") legs.Surface.redeemer_message);
  (* Unsupported escapes refuse, mirroring the canonical lexer's table. *)
  (match Surface.parse_vector_sc_legs "REDEEMER-IS \"a\\nb\"\n" with
   | Ok _ -> assert_failure "J-02: an unsupported escape must refuse"
   | Error message ->
       assert_bool ("J-02: refusal names the escape rule: " ^ message)
         (contains ~sub:"escape" message));
  (match Surface.parse_vector_sc_legs "REDEEMER-IS \"a\\\"\n" with
   | Ok _ -> assert_failure "J-02: a trailing escape must refuse"
   | Error message ->
       assert_bool ("J-02: trailing-escape refusal names the rule: " ^ message)
         (contains ~sub:"escape" message))

let test_j02_compile_canonical_bytes _ =
  assert_message_bytes "J-02" "REDEEMER-IS \"a\\\"b\"\n" "a\"b";
  (* And the raw escape bytes must NOT be baked anywhere. *)
  match compile_message "REDEEMER-IS \"a\\\"b\"\nASSERT \"ben\" IN SIGNERS\n" with
  | Error msg -> assert_failure ("J-02: must compile: " ^ msg)
  | Ok outcome -> (
      match outcome.artifacts with
      | None -> assert_failure "J-02: expected artifacts"
      | Some artifact ->
          let raw =
            "#" ^ Uplc_pp.hex_of_bytes (Bytes.of_string "a\\\"b")
          in
          assert_bool "J-02: raw escape bytes must not survive into the UPLC"
            (not (contains ~sub:raw artifact.uplc_text)))

(** {1 J-03 — internal field invariants raise instead of defaulting} *)

let test_j03_field_index_raises_on_unannounced_field _ =
  (match
     Narrowing_impl.field_index
       { Narrowing_impl.record_name = "r"; fields = []; line = 1 }
       "ghost"
   with
   | index ->
       assert_failure
         (Printf.sprintf
            "J-03: narrowing field_index returned %d for an unannounced field"
            index)
   | exception Invalid_argument message ->
       assert_bool ("J-03: names the missing field: " ^ message)
         (contains ~sub:"ghost" message)
   | exception exn ->
       assert_failure ("J-03: unexpected " ^ Printexc.to_string exn));
  match Script_argument_impl.field_index [] "ghost" with
  | index ->
      assert_failure
        (Printf.sprintf
           "J-03: script-argument field_index returned %d for an unannounced field"
           index)
  | exception Invalid_argument message ->
      assert_bool ("J-03: names the missing field: " ^ message)
        (contains ~sub:"ghost" message)
  | exception exn -> assert_failure ("J-03: unexpected " ^ Printexc.to_string exn)

(** {1 J-04 — legacy -o refuses a flag-like value} *)

let cli =
  match Sys.getenv_opt "KARDA_WO_J_CLI" with
  | Some path -> path
  | None -> assert_failure "KARDA_WO_J_CLI is not set"

let run_cli args =
  let stdout_path = Filename.temp_file "karda-woj-" ".stdout" in
  let stderr_path = Filename.temp_file "karda-woj-" ".stderr" in
  let command =
    String.concat " " (List.map Filename.quote (cli :: args))
    ^ " >" ^ Filename.quote stdout_path
    ^ " 2>" ^ Filename.quote stderr_path
  in
  let exit_code = Sys.command command in
  let read path =
    let ic = open_in_bin path in
    Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
        really_input_string ic (in_channel_length ic))
  in
  let out = read stdout_path in
  let err = read stderr_path in
  Sys.remove stdout_path;
  Sys.remove stderr_path;
  (exit_code, out, err)

let write_temp_source () =
  let path = Filename.temp_file "karda-woj-" ".karda" in
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc "ASSERT \"ben\" IN SIGNERS\n");
  path

let test_j04_legacy_o_rejects_flag_like_value _ =
  let source = write_temp_source () in
  let exit_code, out, err =
    run_cli [ "compile"; source; "-o"; "--not-a-path" ]
  in
  Sys.remove source;
  (* The pre-fix binary swallowed --not-a-path as the output path and
     compiled happily; it must instead refuse like the newer parsers. *)
  assert_bool
    (Printf.sprintf
       "J-04: -o must refuse a flag-like value (exit=%d, out=%s, err=%s)"
       exit_code out err)
    (exit_code <> 0
    && contains ~sub:"karda compile: -o requires an argument" (out ^ "\n" ^ err))

let test_j04_legacy_o_still_takes_paths _ =
  let source = write_temp_source () in
  let output = source ^ ".uplc" in
  let exit_code, out, err = run_cli [ "compile"; source; "-o"; output ] in
  let compiled = Sys.file_exists output in
  if compiled then Sys.remove output;
  Sys.remove source;
  assert_bool
    (Printf.sprintf
       "J-04: a real path is still accepted (exit=%d, out=%s, err=%s)"
       exit_code out err)
    (exit_code = 0 && compiled)

(** {1 J-05 — an op referencing an unbound field is a typed internal error} *)

let test_j05_unbound_redeemer_binder_is_typed_error _ =
  let loc =
    { Cabol_common.Ast.filename = "wo-j";
      line_start = 1; line_end = 1; col_start = 1; col_end = 1 }
  in
  let site name = { F.stable_name = name; loc } in
  let field index =
    { Constr_dispatch.index;
      element = F.Datum_int;
      site = site (Printf.sprintf "f%d" index);
      reject = "reject" }
  in
  let plan : Constr_dispatch.plan =
    { Constr_dispatch.context_var = "ctx";
      scope_id = "karda-wo-j-constr-dispatch";
      datum_constr_tag = 0;
      datum_constr_arity = 2;
      datum_guard_site = site "datum-guard";
      datum_guard_reject = "bad datum";
      projection_site = site "projection";
      dispatch_site = site "dispatch";
      reject = "dispatch reject";
      arms =
        [ { Constr_dispatch.constr_tag = 0;
            constr_arity = 1;
            constr_site = site "arm0";
            (* The op below references redeemer field 7, but the arm binds
               no redeemer fields at all. *)
            redeemer_fields = [];
            ops =
              [ Constr_dispatch.Sha256_eq
                  { preimage = field 7;
                    digest = field 0;
                    site = site "sha";
                    reject = "no" } ];
            terminal_site = site "terminal";
            validated_program = [] } ] }
  in
  match Constr_dispatch.build_fragment plan with
  | Ok _ ->
      assert_failure
        "J-05: an op referencing an unbound redeemer field must not lower"
  | Error _ ->
      assert_failure
        "J-05: expected the internal Invalid_argument, got a fragment error"
  | exception Invalid_argument message ->
      assert_bool ("J-05: names the side and the index: " ^ message)
        (contains ~sub:"redeemer" message && contains ~sub:"7" message)
  | exception Not_found ->
      assert_failure "J-05: the bare Not_found escaped"
  | exception exn ->
      assert_failure ("J-05: unexpected " ^ Printexc.to_string exn)

(** {1 J-06 — fixture_data asserts its Unsupported precondition} *)

let test_j06_fixture_data_precondition_asserts _ =
  match
    Karda_cli_honesty.fixture_data (Karda_cli_honesty.Unsupported "no fixture")
  with
  | _ -> assert_failure "J-06: an Unsupported route must not yield fixture data"
  | exception Invalid_argument message ->
      assert_bool ("J-06: names the precondition: " ^ message)
        (contains ~sub:"fixture_data" message && contains ~sub:"Unsupported" message)
  | exception exn -> assert_failure ("J-06: unexpected " ^ Printexc.to_string exn)

(** {1 J-07 — operands thread the axis-cardinality state} *)

let j07_schema () =
  match
    T.add_projection T.default_schema ~path:[ "tx"; "requested" ]
      ~element:T.String ~axis:T.Signer
  with
  | Ok schema -> schema
  | Error error -> assert_failure (T.string_of_schema_error error)

let test_j07_membership_threads_cardinality_state _ =
  let schema = j07_schema () in
  let pkh name = R.Payment_key_hash (Types.Pub_key_hash.of_string name) in
  let environment signatories_len =
    let signatories =
      List.init signatories_len (fun index -> pkh (string_of_int index))
    in
    match
      R.of_bindings
        [ ([ "tx"; "requested" ],
           R.array ~element:T.String ~axis:T.Signer
             [ R.String "x"; R.String "y" ]);
          ([ "tx"; "signatories" ],
           R.array ~element:T.Payment_key_hash ~axis:T.Signer signatories) ]
    with
    | Ok environment -> environment
    | Error error -> assert_failure (R.string_of_error error)
  in
  let evaluate environment =
    match S.parse "value: tx`requested in tx`signatories" with
    | Error parse_error -> assert_failure (S.string_of_parse_error parse_error)
    | Ok [ { S.node = S.Binding binding; _ } ] -> (
        match T.check_expr ~schema binding.value with
        | Error typed_error -> assert_failure (T.string_of_error typed_error)
        | Ok checked -> R.eval_checked_expr environment checked)
    | Ok _ -> assert_failure "J-07: expected one binding"
  in
  (* The needle records (Signer, 2); the haystack is a second projection of
     the same axis with cardinality 3. Threading makes the disagreement a
     KARD-E2105 instead of silently restarting the state. *)
  (match evaluate (environment 3) with
   | Ok runtime ->
       assert_failure
         ("J-07: mismatched same-axis projections must be rejected, got "
        ^ R.string_of_runtime runtime)
   | Error eval_error ->
       assert_bool
         ("J-07: expected KARD-E2105, got: " ^ eval_error.R.code ^ " "
        ^ eval_error.R.message)
         (eval_error.R.code = "KARD-E2105"
         && contains ~sub:"signer" eval_error.R.message));
  (* Same axis, same cardinality still evaluates. *)
  match evaluate (environment 2) with
  | Ok R.Array { R.payload; _ } ->
      assert_bool "J-07: one boolean per needle" (List.length payload = 2)
  | Ok runtime ->
      assert_failure ("J-07: expected the boolean array, got "
                    ^ R.string_of_runtime runtime)
  | Error error -> assert_failure ("J-07: agreeing cardinalities must evaluate: "
                                 ^ R.string_of_error error)

(** {1 J-08 — lookup rows name the source before the key} *)

let j08_lookup_schema () =
  match
    T.add_keyed_projection T.default_schema
      ~path:[ "rows"; "values" ] ~key:T.Integer ~value:T.Integer
      ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
  with
  | Error error -> assert_failure (T.string_of_schema_error error)
  | Ok schema -> (
      match
        T.add_projection schema ~path:[ "rows"; "keys" ] ~element:T.Integer
          ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
      with
      | Ok schema -> schema
      | Error error -> assert_failure (T.string_of_schema_error error))

let test_j08_lookup_row_names_source_then_key _ =
  let schema = j08_lookup_schema () in
  match S.parse "value: lookup[rows`values; rows`keys; default:7]" with
  | Error parse_error -> assert_failure (S.string_of_parse_error parse_error)
  | Ok [ { S.node = S.Binding binding; _ } ] -> (
      match T.check_expr ~schema binding.value with
      | Error error -> assert_failure (T.string_of_error error)
      | Ok checked ->
          assert_equal ~msg:"J-08: lookup text spells source,key,default"
            ~printer:(fun s -> s)
            "lookup(rows.values,rows.keys,7)"
            (Audit_plan.checked_expr_text checked))
  | Ok _ -> assert_failure "J-08: expected one binding"

(** {1 J-09 — checked_bound raises on a missing plan binding} *)

let j09_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let j09_checked () =
  match
    Fc05_residual.lower_source ~output_guard_id:"fc05-outputs"
      ~signer_guard_id:"fc05-signers" ~output_source:"tx.outputs length"
      ~signer_source:"tx.signatories length" ~output_maximum:(Z.of_int 8)
      ~signer_maximum:(Z.of_int 8) j09_source
  with
  | Ok value -> value
  | Error error -> assert_failure (Fc05_residual.string_of_error error)

let test_j09_checked_bound_raises_on_unknown_binding _ =
  let checked = j09_checked () in
  (* The two real bindings resolve to a bound without raising. *)
  (match Fc05_residual.checked_bound checked "credentials" with
   | _ -> () | exception exn -> assert_failure ("J-09: credentials: " ^ Printexc.to_string exn));
  (match Fc05_residual.checked_bound checked "signers" with
   | _ -> () | exception exn -> assert_failure ("J-09: signers: " ^ Printexc.to_string exn));
  (* A missing binding is a broken internal invariant: raise, naming it —
     the pre-fix code returned whatever bound the caller fabricated. *)
  match Fc05_residual.checked_bound checked "no-such-binding" with
  | bound ->
      assert_failure
        ("J-09: expected Invalid_argument, got the fabricated "
       ^ T.string_of_bound bound)
  | exception Invalid_argument message ->
      assert_bool ("J-09: names the missing binding: " ^ message)
        (contains ~sub:"no-such-binding" message)
  | exception exn -> assert_failure ("J-09: unexpected " ^ Printexc.to_string exn)

let () =
  run_test_tt_main
    ("wo-j-remediation" >::: [
        "J-01 escape-aware comment strip" >:: test_j01_escape_aware_comment_strip;
        "J-01 escaped message compiles to canonical bytes"
        >:: test_j01_compile_escaped_message_with_comment;
        "J-02 REDEEMER-IS records canonical bytes"
        >:: test_j02_redeemer_is_unescaped_bytes;
        "J-02 compiled bytes are canonical" >:: test_j02_compile_canonical_bytes;
        "J-03 field invariants raise" >:: test_j03_field_index_raises_on_unannounced_field;
        "J-04 legacy -o refuses flag-like value"
        >:: test_j04_legacy_o_rejects_flag_like_value;
        "J-04 legacy -o still takes paths" >:: test_j04_legacy_o_still_takes_paths;
        "J-05 unbound redeemer binder is a typed error"
        >:: test_j05_unbound_redeemer_binder_is_typed_error;
        "J-06 fixture_data asserts its precondition"
        >:: test_j06_fixture_data_precondition_asserts;
        "J-07 membership threads cardinality state"
        >:: test_j07_membership_threads_cardinality_state;
        "J-08 lookup row spells source,key,default"
        >:: test_j08_lookup_row_names_source_then_key;
        "J-09 checked_bound raises on unknown binding"
        >:: test_j09_checked_bound_raises_on_unknown_binding;
     ])
