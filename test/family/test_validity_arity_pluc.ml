(* S-01 integration gate: retained family artifacts must pass the real PluC
   parser and evaluator with the ScriptContext/Data ABI used by the routes. *)

open OUnit2

module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

type capture = { status : int; stdout : string; stderr : string }

let root =
  let rec find_from directory =
    if Sys.file_exists (Filename.concat directory "examples/family/PORTFOLIO.md")
    then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then
        failwith "cannot find project root containing examples/family/PORTFOLIO.md"
      else find_from parent
  in
  find_from (Sys.getcwd ())

let family_path parts =
  List.fold_left Filename.concat root ("examples" :: "family" :: parts)

let read_file path = In_channel.with_open_text path In_channel.input_all

let read_binary path =
  In_channel.with_open_bin path In_channel.input_all

let contains text needle =
  let n = String.length needle in
  let rec loop index =
    if index + n > String.length text then false
    else if String.sub text index n = needle then true
    else loop (index + 1)
  in
  n = 0 || loop 0

let has_positive_cost text =
  let positive_value_after marker =
    let marker_length = String.length marker in
    let rec find_marker index =
      if index + marker_length > String.length text then None
      else if String.sub text index marker_length = marker then Some (index + marker_length)
      else find_marker (index + 1)
    in
    match find_marker 0 with
    | None -> false
    | Some start ->
        let rec skip_space index =
          if index < String.length text && text.[index] = ' ' then
            skip_space (index + 1)
          else index
        in
        let first = skip_space start in
        let rec consume_digits index =
          if index < String.length text then
            let code = Char.code text.[index] in
            if code >= Char.code '0' && code <= Char.code '9' then
              consume_digits (index + 1)
            else index
          else index
        in
        let last = consume_digits first in
        first < last
        &&
        let rec has_nonzero index =
          if index >= last then false
          else if text.[index] <> '0' then true
          else has_nonzero (index + 1)
        in
        has_nonzero first
  in
  positive_value_after "cpu:" && positive_value_after "mem:"

let run_command command =
  let stdout_path = Filename.temp_file "s01_pluc_" ".stdout" in
  let stderr_path = Filename.temp_file "s01_pluc_" ".stderr" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let shell_command =
        Printf.sprintf "%s > %s 2> %s" command (Filename.quote stdout_path)
          (Filename.quote stderr_path)
      in
      let status = Sys.command shell_command in
      { status; stdout = read_binary stdout_path; stderr = read_file stderr_path })

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "S-01 PluC gate requires pluc on PATH; refusing to silently skip"

let pluc_version () =
  let output_path = Filename.temp_file "s01_pluc_" ".version" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove output_path with Sys_error _ -> ())
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "pluc --version > %s 2>&1" (Filename.quote output_path))
      in
      assert_equal ~msg:"pluc --version" 0 status;
      String.trim (read_file output_path))

let replace_all text needle replacement =
  let n = String.length needle in
  let b = Buffer.create (String.length text) in
  let rec loop index =
    if index >= String.length text then ()
    else if index + n <= String.length text && String.sub text index n = needle
    then (Buffer.add_string b replacement; loop (index + n))
    else (Buffer.add_char b text.[index]; loop (index + 1))
  in
  if n = 0 then text else (loop 0; Buffer.contents b)

let pluc_data data =
  let rendered =
    Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  in
  List.fold_left
    (fun text (from_, to_) -> replace_all text from_ to_)
    rendered
    [ ("(constr ", "(Constr "); ("(map ", "(Map ");
      ("(list ", "(List "); ("(i ", "(I "); ("(b ", "(B ") ]

let frozen_ben =
  match Cabol_backend.Residual_line_dsl.decode_hex
          "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b" with
  | Some bytes when Bytes.length bytes = 28 -> Bytes.to_string bytes
  | _ -> failwith "frozen c32.credential:ben is not 28 bytes"

let context ~beneficiary ~lower =
  Fixture.to_script_context_data ~signatories:[ beneficiary ] ~validity_lower:lower
    ~output_addrs:[ (beneficiary, 50) ]
    (Fixture.Spending
       { tx_id = "c01tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 10;
         lovelace_need = 5;
         datum_beneficiary = beneficiary })

let replace_field index replacement fields =
  List.mapi (fun current field -> if current = index then replacement else field)
    fields

let context_with_validity_fields fields context =
  match context with
  | U.Constr (context_tag, context_fields)
    when Z.equal context_tag (Z.of_int P.ScriptContext.constr_tag) -> (
      match List.nth_opt context_fields P.ScriptContext.txinfo_idx with
      | Some (U.Constr (txinfo_tag, txinfo_fields))
        when Z.equal txinfo_tag (Z.of_int P.TxInfo.constr_tag) ->
          let validity = U.Constr (Z.of_int P.Interval.constr_tag, fields) in
          U.Constr
            ( Z.of_int P.ScriptContext.constr_tag,
              replace_field P.ScriptContext.txinfo_idx
                (U.Constr
                   ( Z.of_int P.TxInfo.constr_tag,
                     replace_field P.TxInfo.valid_range validity txinfo_fields ))
                context_fields )
      | _ -> assert_failure "canonical context has no V3 TxInfo constructor")
  | _ -> assert_failure "canonical context has no V3 ScriptContext constructor"

let artifact_or_fail label (outcome : Cabol_backend.Compile.compile_outcome) =
  match outcome.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (Printf.sprintf "%s did not produce an artifact: %s" label
           (String.concat "; "
              (List.map Diag.to_string outcome.diagnostics)))

let compile route path source =
  match route with
  | `AdaBasic ->
      artifact_or_fail ("AdaBasic " ^ path)
        (Cabol_adabasic.Surface.parse_and_compile source)
  | `PasCard ->
      artifact_or_fail ("PasCard " ^ path) (Cabol_pascard.Pascard.compile_source source)

let run_artifact ?(parameters = []) ?(costs = false) ~label (arts : Arts.t) data =
  let source_path = Filename.temp_file "s01_pluc_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove source_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin source_path in
      Fun.protect ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output arts.uplc_text);
      let command =
        String.concat " "
          ([ "pluc"; "--timeout"; "15" ]
          @ (if costs then [ "--costs-stdout" ] else [])
          @ List.concat_map (fun argument -> [ "--arg"; Filename.quote argument ]) parameters
          @ [ "--arg";
            Filename.quote (pluc_data data); Filename.quote source_path ]
          )
      in
      let result = run_command command in
      Printf.printf "%s status=%d stderr=%s\n%!" label result.status
        (String.trim result.stderr);
      result)

let canonical_bounds =
  match Fixture.data_teaching_valid_range ~lower:1000 ~upper:2000000 () with
  | U.Constr (_, [ lower; upper ]) -> lower, upper
  | _ -> failwith "canonical V3 fixture must contain two bounds"

(* PluC can return a lambda with exit 0. Only a fully evaluated V3 Unit
   result counts as validator acceptance; the optional cost line follows it. *)
let is_unit_result stdout =
  match String.split_on_char '\n' (String.trim stdout) with
  | first :: _ -> String.trim first = "(program 1.1.0 (con unit ()))"
  | [] -> false

let assert_pluc_pair ~beneficiary ~parameters ~label arts =
  let lower_bound, upper_bound = canonical_bounds in
  let exact_two =
    run_artifact ~parameters ~costs:true ~label:(label ^ " exact-two") arts
      (context_with_validity_fields
         [ lower_bound; upper_bound ]
         (context ~beneficiary ~lower:1000))
  in
  assert_equal ~msg:(label ^ " exact-two PluC evaluation") 0 exact_two.status;
  assert_bool (label ^ " exact-two result is unit success")
    (is_unit_result exact_two.stdout);
  assert_bool (label ^ " exact-two PluC cost is positive")
    (has_positive_cost (exact_two.stdout ^ exact_two.stderr));
  List.iter
    (fun (shape, fields) ->
      let malformed =
        run_artifact ~parameters ~label:(label ^ " malformed-" ^ shape) arts
          (context_with_validity_fields fields (context ~beneficiary ~lower:1000))
      in
      assert_bool (label ^ " malformed-" ^ shape ^ " rejects")
        (malformed.status <> 0);
      assert_bool (label ^ " malformed-" ^ shape ^ " is a PluC evaluation error")
        (contains (malformed.stdout ^ malformed.stderr) "Evaluation error"))
    [ ("empty", []); ("one", [ lower_bound ]);
      ( "three",
        [ lower_bound; upper_bound; upper_bound ] ) ];
  let negative = run_artifact ~parameters ~label:(label ^ " negative") arts (context ~beneficiary ~lower:999) in
  assert_bool (label ^ " early-validity context rejects") (negative.status <> 0);
  assert_bool (label ^ " rejection is a PluC evaluation error")
    (contains (negative.stdout ^ negative.stderr) "Evaluation error")

let assert_flat_parses ~label (arts : Arts.t) =
  let source_path = Filename.temp_file "s01_pluc_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove source_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin source_path in
      Fun.protect ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output arts.uplc_text);
      let result =
        run_command
          (String.concat " "
             [ "pluc"; "--echo"; "--output-format"; "flat";
               Filename.quote source_path ])
      in
      assert_equal ~msg:(label ^ " PluC flat parse") 0 result.status;
      assert_bool (label ^ " flat output is nonempty") (result.stdout <> ""))

let check_case ?(beneficiary = frozen_ben) ?(parameters = []) ~label route relative_path =
  let path = family_path relative_path in
  let arts = compile route path (read_file path) in
  assert_flat_parses ~label arts;
  assert_pluc_pair ~beneficiary ~parameters ~label arts

let test_retained_routes _ =
  require_pluc ();
  Printf.printf "S-01 PluC version: %s\n%!" (pluc_version ());
  check_case ~label:"AdaBasic FC01 Claim"
    `AdaBasic [ "contracts"; "FC01-vesting"; "adabasic"; "claim.abas" ];
  check_case
    ~parameters:
      [ "(con bytestring #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b)";
        "(con integer 1000)"; "(con integer 40)" ]
    ~label:"AdaBasic FC05 Claim"
    `AdaBasic
    [ "contracts"; "FC05-vault-claim-cancel"; "adabasic"; "claim.abas" ];
  check_case ~label:"PasCard FC01 Claim"
    `PasCard [ "contracts"; "FC01-vesting"; "pascard"; "claim.pascard" ];
  (* FAM-2 (user decision 2026-11-03): the checked-in FC05 claim stem
     declares ben as the family's frozen credential
     (82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b), so the
     retained route runs with those real key bytes — the raw three-byte
     teaching atom no longer denotes a key hash. *)
  check_case ~label:"PasCard FC05 Claim"
    `PasCard
    [ "contracts"; "FC05-vault-claim-cancel"; "pascard"; "claim.pascard" ];
  (* This is the shared family portfolio seam, not an inline duplicate. *)
  check_case ~label:"AdaBasic checked-in portfolio FC01"
    `AdaBasic [ "contracts"; "FC01-vesting"; "adabasic"; "port.abas" ]

let test_missing_parameters_are_not_acceptance _ =
  require_pluc ();
  let path = family_path [ "contracts"; "FC05-vault-claim-cancel"; "adabasic"; "claim.abas" ] in
  let arts = compile `AdaBasic path (read_file path) in
  let result = run_artifact ~label:"AdaBasic FC05 under-applied" arts (context ~beneficiary:frozen_ben ~lower:1000) in
  assert_equal ~msg:"PluC may successfully return a partially applied lambda" 0 result.status;
  assert_bool "omitted policy parameters are not validator acceptance"
    (not (is_unit_result result.stdout))

(* FAM-2 (user decision 2026-11-03): the raw teaching-atom form — bare
   ben with no declared const — is a located [PASC-P5-E028] refusal, not
   an alternate identity. The declared checked-in stem evaluates as
   before: the frozen key bytes accept, the raw three bytes reject. *)
let test_raw_teaching_credential_is_not_canonical _ =
  require_pluc ();
  (* The undeclared form, spelled verbatim as the pre-FAM-2 claim stem:
     bare ben with no const declaration. *)
  let undeclared_src =
    "program VaultS3ResidualSc;\nparams Context\nbegin\n\
     \  require Context.Tx.SignedBy(ben);\n\
     \  require Context.Validity.StartsAtOrAfter(1000);\n\
     \  require Context.Tx.ValuePaidToAtLeast(ben, 40);\n\
     \  accept\n\
     end.\n"
  in
  let out = Cabol_pascard.Pascard.compile_source undeclared_src in
  assert_equal ~msg:"undeclared ben: no artifacts" None
    out.Cabol_backend.Compile.artifacts;
  let matching =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error
        && String.equal d.Cabol_backend.Diagnostic.code "PASC-P5-E028")
      out.Cabol_backend.Compile.diagnostics
  in
  assert_bool
    ("undeclared ben: missing PASC-P5-E028 among "
    ^ String.concat "; "
        (List.map Cabol_backend.Diagnostic.to_string
           out.Cabol_backend.Compile.diagnostics))
    (matching <> []);
  List.iter
    (fun (d : Cabol_backend.Diagnostic.t) ->
      match d.Cabol_backend.Diagnostic.primary with
      | None ->
          assert_failure "undeclared ben: PASC-P5-E028 missing primary span"
      | Some loc ->
          assert_bool "undeclared ben: PASC-P5-E028 is located"
            (loc.Cabol_backend.Diagnostic.line_start > 0))
    matching;
  (match matching with
  | diag :: _ ->
      assert_bool "undeclared ben: names the identifier"
        (contains diag.Cabol_backend.Diagnostic.message "\"ben\"");
      assert_bool "undeclared ben: carries the declare-const spelling"
        (contains diag.Cabol_backend.Diagnostic.message "declare const ben");
      assert_bool "undeclared ben: names PAS-08"
        (contains diag.Cabol_backend.Diagnostic.message "PAS-08")
  | [] -> assert_failure "undeclared ben: missing PASC-P5-E028");
  (* The declared form evaluates as before. *)
  let path = family_path
      [ "contracts"; "FC05-vault-claim-cancel"; "pascard"; "claim.pascard" ] in
  let arts = compile `PasCard path (read_file path) in
  let run beneficiary label =
    run_artifact ~label arts (context ~beneficiary ~lower:1000)
  in
  let correct = run frozen_ben "PasCard declared frozen credential" in
  assert_equal ~msg:"declared frozen credential evaluates" 0 correct.status;
  assert_bool "declared frozen credential yields Unit"
    (is_unit_result correct.stdout);
  let wrong = run "ben" "PasCard raw teaching bytes" in
  assert_bool "raw teaching bytes cannot replace the declared credential"
    (wrong.status <> 0);
  assert_bool "raw teaching-bytes signer is an evaluation error"
    (contains (wrong.stdout ^ wrong.stderr) "Evaluation error")

let suite = "validity-arity-pluc" >::: [
  "retained routes" >:: test_retained_routes;
  "missing parameters are not acceptance" >:: test_missing_parameters_are_not_acceptance;
  "raw teaching credential identity" >:: test_raw_teaching_credential_is_not_canonical;
]

let () = run_test_tt_main suite
