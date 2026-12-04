(* RED: AdaBasic public D1/D2/D3 route blockers.

   Distinguishes compile failure, success-without-artifact, and semantic
   mismatch on the exact public compile profile and frozen fc01-claim-accept
   bytes.  The suite is closed only when every enrolled blocker is gone. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend
open Cabol_uplc.Uplc_ast

let rec find_repo_root directory =
  let project = Filename.concat directory "dune-project" in
  let marker =
    Filename.concat directory
      "examples/family/contracts/FC01-vesting/adabasic/port.abas"
  in
  if Sys.file_exists project && Sys.file_exists marker then Some directory
  else
    let parent = Filename.dirname directory in
    if String.equal parent directory then None
    else find_repo_root parent

let repo_root =
  match find_repo_root (Sys.getcwd ()) with
  | Some root -> root
  | None -> (
      match find_repo_root (Filename.dirname Sys.executable_name) with
      | Some root -> root
      | None -> assert_failure "cannot locate repository root")

let resolve name relative candidates =
  match Sys.getenv_opt name with
  | Some value when Sys.file_exists value -> value
  | _ ->
      let candidates =
        Filename.concat repo_root relative
        :: Filename.concat (Sys.getcwd ()) relative
        :: List.map (Filename.concat (Filename.dirname Sys.argv.(0))) candidates
      in
      (match List.find_opt Sys.file_exists candidates with
       | Some path -> path
       | None ->
           assert_failure
             (Printf.sprintf "%s cannot be resolved (%s)" name relative))

let cli =
  resolve "ADABASIC_D123_CLI" "_build/default/src/adabasic/adabasic_main.exe"
    [ "../../src/adabasic/adabasic_main.exe" ]

let frozen_path =
  resolve "ADABASIC_FROZEN_SEMANTIC" "test/family/frozen_semantic_cases.json"
    [ "../../../test/family/frozen_semantic_cases.json" ]

let family_source relative =
  let path = Filename.concat repo_root relative in
  if Sys.file_exists path then path
  else
    let from_cwd = Filename.concat (Sys.getcwd ()) ("../../../" ^ relative) in
    if Sys.file_exists from_cwd then from_cwd
    else assert_failure ("missing enrolled source " ^ relative)

let missing_artifact_routes =
  [ ("FC01/claim", "examples/family/contracts/FC01-vesting/adabasic/claim.abas");
    ("FC01/refund", "examples/family/contracts/FC01-vesting/adabasic/refund.abas");
    ("FC02/hello-owner",
     "examples/family/contracts/FC02-hello-owner/adabasic/port.abas");
    ("FC03/multisig-threshold",
     "examples/family/contracts/FC03-multisig-threshold/adabasic/port.abas");
    ("FC04/nft-mint-one-shot",
     "examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas");
    ("FC07/gift-simple",
     "examples/family/contracts/FC07-gift-simple/adabasic/port.abas") ]

let fc01_port_path =
  family_source "examples/family/contracts/FC01-vesting/adabasic/port.abas"

let frozen_claim_accept_id = "fc01-claim-accept"

let frozen_claim_accept_sha =
  "a9223061e7ee9464b7b8ae439c4b60165be6cacc028fdf02d3254b85c5ca168b"

let read path = In_channel.with_open_bin path In_channel.input_all

let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      Array.iter
        (fun name -> remove_tree (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path
  | _ -> Unix.unlink path

let with_temp_dir f =
  let root = Filename.temp_file "adabasic-d123-" "" in
  Sys.remove root;
  Unix.mkdir root 0o700;
  Fun.protect ~finally:(fun () -> if Sys.file_exists root then remove_tree root)
    (fun () -> f root)

type cli_result = {
  status : int;
  stdout : string;
  stderr : string;
  pretty : string;
}

let run_public_compile ~source ~root =
  let pretty = Filename.concat root "out.uplc" in
  let compact = Filename.concat root "out.compact.uplc" in
  let source_map = Filename.concat root "out.uplc.map" in
  let fingerprint = Filename.concat root "out.fingerprint" in
  let blueprint = Filename.concat root "out.blueprint" in
  let stdout_path = Filename.concat root "stdout" in
  let stderr_path = Filename.concat root "stderr" in
  let command =
    String.concat " "
      (List.map Filename.quote
         [ cli; "compile"; "--family-diagnostic"; "--source"; source; "--out";
           pretty; "--compact-out"; compact; "--map"; source_map;
           "--fingerprint"; fingerprint; "--blueprint"; blueprint ]
      @ [ ">"; Filename.quote stdout_path; "2>"; Filename.quote stderr_path ])
  in
  let status = Sys.command command in
  { status;
    stdout = (if Sys.file_exists stdout_path then read stdout_path else "");
    stderr = (if Sys.file_exists stderr_path then read stderr_path else "");
    pretty }

let diagnostic_of_stderr stderr =
  try
    match Yojson.Safe.from_string stderr with
    | `Assoc fields ->
        let code =
          match List.assoc_opt "code" fields with
          | Some (`String value) -> Some value
          | _ -> None
        in
        let span =
          match List.assoc_opt "span" fields with
          | Some (`Assoc span) ->
              let integer name =
                match List.assoc_opt name span with
                | Some (`Int value) -> Some value
                | _ -> None
              in
              (match
                 ( integer "line_start", integer "column_start",
                   integer "line_end", integer "column_end" )
               with
               | Some a, Some b, Some c, Some d -> Some (a, b, c, d)
               | _ -> None)
          | _ -> None
        in
        (code, span)
    | _ -> (None, None)
  with Yojson.Json_error _ -> (None, None)

let format_diagnostic stderr =
  match diagnostic_of_stderr stderr with
  | Some code, Some (ls, cs, le, ce) ->
      Printf.sprintf "%s span=(%d,%d,%d,%d) stderr=%S" code ls cs le ce stderr
  | Some code, None -> Printf.sprintf "%s stderr=%S" code stderr
  | None, _ -> Printf.sprintf "unstructured stderr=%S" stderr

type compile_class =
  | Compile_failure of string
  | Success_without_artifact of string
  | Compiled

let classify_public_compile route source =
  with_temp_dir (fun root ->
      let result = run_public_compile ~source ~root in
      let pretty_exists = Sys.file_exists result.pretty in
      if result.status = 0 && pretty_exists && result.stdout = "" then Compiled
      else if result.status = 0 && not pretty_exists then
        Success_without_artifact
          (Printf.sprintf
             "%s: public compile exited 0 without out.uplc stdout=%S stderr=%S"
             route result.stdout result.stderr)
      else
        Compile_failure
          (Printf.sprintf
             "%s: public compile failure status=%d stdout=%S %s pretty=%b"
             route result.status result.stdout
             (format_diagnostic result.stderr) pretty_exists))

let hex_digit c =
  match c with
  | '0' .. '9' -> Char.code c - Char.code '0'
  | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
  | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
  | _ -> assert_failure "invalid frozen hex digit"

let hex_to_bytes hex =
  assert_bool "even hex" (String.length hex mod 2 = 0);
  Bytes.init (String.length hex / 2) (fun i ->
      Char.chr (hex_digit hex.[i * 2] lsl 4 + hex_digit hex.[i * 2 + 1]))

let bytes_of_hex hex = Bytes.to_string (hex_to_bytes hex)

let fc04_authority_txid = bytes_of_hex (String.make 64 '1')

let fc04_current_policy =
  bytes_of_hex "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let fc07_beneficiary =
  bytes_of_hex "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let eval artifacts input =
  Eval_reference.evaluate_validator_with_data artifacts input

let assert_unit_success label artifacts input =
  let outcome = eval artifacts input in
  assert_bool
    (Printf.sprintf "%s: expected success-unit, got %s" label
       (Eval_reference.string_of_outcome outcome))
    (Eval_reference.is_unit_success outcome)

let assert_validator_failure label artifacts input =
  let outcome = eval artifacts input in
  assert_bool
    (Printf.sprintf "%s: expected validator-failure, got %s" label
       (Eval_reference.string_of_outcome outcome))
    (Eval_reference.is_failure outcome)

let fc04_context ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = fc04_current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0 })

let fc07_context signatories =
  let context =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = String.make 32 '\x11';
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = fc07_beneficiary })
  in
  match context with
  | Constr
      ( context_tag,
        [ txinfo; redeemer;
          Constr (script_info_tag, [ tx_out_ref; Constr (just_tag, [ _ ]) ]) ]
      ) ->
      Constr
        ( context_tag,
          [ txinfo; redeemer;
            Constr
              ( script_info_tag,
                [ tx_out_ref;
                  Constr
                    (just_tag, [ Constr (Z.zero, [ B (Bytes.of_string fc07_beneficiary) ]) ])
                ] ) ] )
  | _ -> assert_failure "fixture did not produce a Spending ScriptContext"

let replace_fc07_datum maybe_datum signatories =
  match fc07_context signatories with
  | Constr
      ( context_tag,
        [ txinfo; redeemer;
          Constr (script_info_tag, [ tx_out_ref; _current_datum ]) ] ) ->
      Constr
        ( context_tag,
          [ txinfo; redeemer;
            Constr (script_info_tag, [ tx_out_ref; maybe_datum ]) ] )
  | _ -> assert_failure "fixture lost its Spending datum position"

let general_boolean_source =
  let literal character = String.make 56 character in
  String.concat "\n"
    [ "CONTRACT GeneralBoolean";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST A AS PaymentKeyHash = PaymentKeyHash(\"" ^ literal 'a' ^ "\")";
      "CONST B AS PaymentKeyHash = PaymentKeyHash(\"" ^ literal 'b' ^ "\")";
      "CONST C AS PaymentKeyHash = PaymentKeyHash(\"" ^ literal 'c' ^ "\")";
      "CONST D AS PaymentKeyHash = PaymentKeyHash(\"" ^ literal 'd' ^ "\")";
      "REQUIRE TRANSACTION_SIGNED_BY(A) OR (TRANSACTION_SIGNED_BY(B) AND (TRANSACTION_SIGNED_BY(C) OR TRANSACTION_SIGNED_BY(D)))";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let test_general_boolean_non_threshold_tree _ =
  let outcome =
    Adabasic_canonical_cli.compile_source_for_output
      ~output_file:"general-boolean.uplc" ~filename:"general-boolean.abas"
      general_boolean_source
  in
  let artifacts =
    match outcome.Compile.artifacts with
    | Some artifacts when not (Diagnostic.has_error outcome.diagnostics) ->
        artifacts
    | _ ->
        assert_failure
          ("general Boolean compile failed: "
          ^ String.concat "; "
              (List.map Diagnostic.to_string outcome.diagnostics))
  in
  let key character = bytes_of_hex (String.make 56 character) in
  let context signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  assert_unit_success "general Boolean accepts its left leaf" artifacts
    (context [ key 'a' ]);
  assert_unit_success "general Boolean accepts nested B AND C" artifacts
    (context [ key 'b'; key 'c' ]);
  assert_unit_success "general Boolean accepts nested B AND D" artifacts
    (context [ key 'b'; key 'd' ]);
  assert_validator_failure "general Boolean rejects B alone" artifacts
    (context [ key 'b' ]);
  assert_validator_failure "general Boolean rejects C OR D without B" artifacts
    (context [ key 'c'; key 'd' ])

let rec parse_data = function
  | `List [ `String "b"; `String hex ] -> B (hex_to_bytes hex)
  | `List [ `String "i"; `Int n ] -> I (Z.of_int n)
  | `List [ `String "c"; `Int tag; `List fields ] ->
      Constr (Z.of_int tag, List.map parse_data fields)
  | `List [ `String "l"; `List items ] -> DataList (List.map parse_data items)
  | `List [ `String "m"; `List pairs ] ->
      Map
        (List.map
           (function
             | `List [ key; value ] -> (parse_data key, parse_data value)
             | _ -> assert_failure "malformed frozen map pair")
           pairs)
  | _ -> assert_failure "malformed frozen data node"

type semantic_case = {
  id : string;
  expected : string;
  input : data;
}

let frozen_cases ~policy ~variant =
  let fail location = assert_failure ("invalid frozen cases at " ^ location) in
  let string location = function `String value -> value | _ -> fail location in
  let cases =
    match Yojson.Safe.from_file frozen_path with
    | `Assoc fields -> (
        match List.assoc_opt "semantic_cases" fields with
        | Some (`List cases) -> cases
        | _ -> fail "$.semantic_cases")
    | _ -> fail "$"
  in
  cases
  |> List.filter_map (function
       | `Assoc fields ->
           let field name = List.assoc_opt name fields in
           if
             field "policy" = Some (`String policy)
             && field "variant" = Some (`String variant)
           then
             Some
               { id = string "id" (Option.get (field "id"));
                 expected = string "expected" (Option.get (field "expected"));
                 input = parse_data (Option.get (field "input")) }
           else None
       | _ -> fail "$.semantic_cases[]")

let compile_route route relative =
  let path = family_source relative in
  (match classify_public_compile route path with
  | Compiled -> ()
  | Compile_failure message | Success_without_artifact message ->
      assert_failure message);
  let source = read path in
  let outcome =
    Adabasic_canonical_cli.compile_source_for_output
      ~output_file:(path ^ ".uplc") ~filename:path source
  in
  match outcome.Compile.artifacts with
  | Some artifacts when not (Diagnostic.has_error outcome.diagnostics) ->
      artifacts
  | _ ->
      assert_failure
        (route ^ ": public API compile failed: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string outcome.diagnostics))

let assert_frozen_vectors ~route ~policy ~variant artifacts =
  let cases = frozen_cases ~policy ~variant in
  assert_bool (route ^ ": frozen vector set is nonempty") (cases <> []);
  List.iter
    (fun case ->
      let actual =
        Eval_reference.evaluate_validator_with_data artifacts case.input
      in
      let matches =
        match case.expected with
        | "success-unit" -> Eval_reference.is_unit_success actual
        | "validator-failure" -> Eval_reference.is_failure actual
        | expected -> assert_failure (case.id ^ ": unknown expected " ^ expected)
      in
      assert_bool
        (Printf.sprintf "%s/%s: expected %s, got %s" route case.id
           case.expected (Eval_reference.string_of_outcome actual))
        matches)
    cases

let load_fc01_claim_accept () =
  match Yojson.Safe.from_file frozen_path with
  | `Assoc fields -> (
      match List.assoc_opt "semantic_cases" fields with
      | Some (`List cases) ->
          let found =
            List.find_opt
              (function
                | `Assoc case -> (
                    match List.assoc_opt "id" case with
                    | Some (`String id) -> String.equal id frozen_claim_accept_id
                    | _ -> false)
                | _ -> false)
              cases
          in
          (match found with
          | Some (`Assoc case) ->
              let sha =
                match List.assoc_opt "input_sha256" case with
                | Some (`String value) -> value
                | _ -> assert_failure "fc01-claim-accept missing input_sha256"
              in
              assert_equal ~msg:"frozen fc01-claim-accept bytes"
                frozen_claim_accept_sha sha;
              let expected =
                match List.assoc_opt "expected" case with
                | Some (`String value) -> value
                | _ -> assert_failure "fc01-claim-accept missing expected"
              in
              assert_equal ~msg:"frozen fc01-claim-accept expected"
                "success-unit" expected;
              (match List.assoc_opt "input" case with
              | Some input -> parse_data input
              | None -> assert_failure "fc01-claim-accept missing input")
          | _ -> assert_failure "frozen semantic cases omit fc01-claim-accept")
      | _ -> assert_failure "frozen semantic_cases missing")
  | _ -> assert_failure "frozen cases root must be an object"

let compile_fc01_port () =
  let source = read fc01_port_path in
  let outcome = Surface.parse_and_compile source in
  match outcome.Compile.artifacts with
  | Some artifacts when not (Diagnostic.has_error outcome.diagnostics) ->
      Ok artifacts
  | Some _ ->
      Error
        (Printf.sprintf
           "FC01/port: Surface compiled with error diagnostics: %s"
           (String.concat "; "
              (List.map Diagnostic.to_string outcome.diagnostics)))
  | None ->
      Error
        (Printf.sprintf "FC01/port: Surface produced no artifact: %s"
           (String.concat "; "
              (List.map Diagnostic.to_string outcome.diagnostics)))

let test_fc01_claim_public_route _ =
  let route = "FC01/claim" in
  let artifacts =
    compile_route route
      "examples/family/contracts/FC01-vesting/adabasic/claim.abas"
  in
  assert_frozen_vectors ~route ~policy:"FC01" ~variant:"vesting-claim"
    artifacts

let test_fc01_port_public_route _ =
  let route = "FC01/port" in
  let artifacts =
    compile_route route
      "examples/family/contracts/FC01-vesting/adabasic/port.abas"
  in
  assert_frozen_vectors ~route ~policy:"FC01" ~variant:"vesting-claim"
    artifacts

let test_fc02_exact_message_and_signer_public_route _ =
  let route = "FC02/hello-owner" in
  let artifacts =
    compile_route route
      "examples/family/contracts/FC02-hello-owner/adabasic/port.abas"
  in
  assert_frozen_vectors ~route ~policy:"FC02" ~variant:"hello-owner" artifacts

let test_fc03_boolean_two_of_three_public_route _ =
  let route = "FC03/multisig-threshold" in
  let artifacts =
    compile_route route
      "examples/family/contracts/FC03-multisig-threshold/adabasic/port.abas"
  in
  assert_frozen_vectors ~route ~policy:"FC03" ~variant:"multisig-threshold"
    artifacts

let test_fc04_minting_authority_public_route _ =
  let route = "FC04/nft-mint-one-shot" in
  let artifacts =
    compile_route route
      "examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas"
  in
  assert_frozen_vectors ~route ~policy:"FC04" ~variant:"nft-mint-one-shot"
    artifacts;
  let one_token = [ (fc04_current_policy, [ ("nft", 1) ]) ] in
  let authority = (fc04_authority_txid, 0) in
  let unrelated_inputs count =
    List.init count (fun index ->
        (String.make 32 (Char.chr (index + 2)), index + 1))
  in
  assert_unit_success "FC04 preserves eight-input acceptance" artifacts
    (fc04_context ~entries:one_token
       ~input_refs:(authority :: unrelated_inputs 7));
  assert_unit_success "FC04 accepts nine inputs within I64" artifacts
    (fc04_context ~entries:one_token
       ~input_refs:(authority :: unrelated_inputs 8));
  assert_unit_success "FC04 accepts authority last at I64" artifacts
    (fc04_context ~entries:one_token
       ~input_refs:(unrelated_inputs 63 @ [ authority ]));
  (* Limit removal, 2026-10-14: 65 inputs are not a length reject. *)
  assert_unit_success "FC04 accepts authority last at I65" artifacts
    (fc04_context ~entries:one_token
       ~input_refs:(unrelated_inputs 64 @ [ authority ]));
  assert_unit_success "FC04 accepts early authority with an I65 tail" artifacts
    (fc04_context ~entries:one_token
       ~input_refs:(authority :: unrelated_inputs 64));
  let unrelated_policies count =
    List.init count (fun index ->
        (String.make 28 (Char.chr (index + 2)), [ ("other", 2) ]))
  in
  assert_unit_success "FC04 preserves eight-policy acceptance" artifacts
    (fc04_context
       ~entries:(one_token @ unrelated_policies 7)
       ~input_refs:[ authority ]);
  assert_unit_success "FC04 accepts nine mint policies within P64" artifacts
    (fc04_context
       ~entries:(one_token @ unrelated_policies 8)
       ~input_refs:[ authority ]);
  assert_unit_success "FC04 accepts current policy last at P64" artifacts
    (fc04_context
       ~entries:(unrelated_policies 63 @ one_token)
       ~input_refs:[ authority ]);
  (* Limit removal, 2026-10-14: 65 policies are not a length reject. *)
  assert_unit_success "FC04 accepts current policy last at P65" artifacts
    (fc04_context
       ~entries:(unrelated_policies 64 @ one_token)
       ~input_refs:[ authority ]);
  assert_unit_success "FC04 accepts early current policy with a P65 tail" artifacts
    (fc04_context
       ~entries:(one_token @ unrelated_policies 64)
       ~input_refs:[ authority ])

let test_fc07_datum_beneficiary_public_route _ =
  let route = "FC07/gift-simple" in
  let artifacts =
    compile_route route
      "examples/family/contracts/FC07-gift-simple/adabasic/port.abas"
  in
  assert_frozen_vectors ~route ~policy:"FC07" ~variant:"gift-simple" artifacts;
  assert_unit_success "FC07 direct datum accepts exactly MAX8 signatories"
    artifacts (fc07_context (List.init 8 (fun _ -> fc07_beneficiary)));
  (* Limit removal, 2026-10-14: nine signers are not a length reject. *)
  assert_unit_success "FC07 direct datum accepts MAX8+1 signatories"
    artifacts (fc07_context (List.init 9 (fun _ -> fc07_beneficiary)));
  assert_validator_failure "FC07 direct datum rejects absent datum" artifacts
    (replace_fc07_datum (Constr (Z.one, [])) [ fc07_beneficiary ]);
  assert_validator_failure "FC07 direct datum rejects wrong datum arity"
    artifacts
    (replace_fc07_datum (Constr (Z.zero, [ I Z.zero; I Z.one ]))
       [ fc07_beneficiary ])

let test_d123_public_route_blockers _ =
  let blockers = ref [] in
  let add message = blockers := message :: !blockers in
  List.iter
    (fun (route, relative) ->
      let source = family_source relative in
      match classify_public_compile route source with
      | Compiled -> ()
      | Compile_failure message | Success_without_artifact message ->
          add message)
    missing_artifact_routes;
  (match compile_fc01_port () with
  | Error message -> add message
  | Ok artifacts ->
      let input = load_fc01_claim_accept () in
      let outcome = Eval_reference.evaluate_validator_with_data artifacts input in
      if not (Eval_reference.is_unit_success outcome) then
        add
          (Printf.sprintf
             "FC01/port: semantic mismatch on %s: expected Accept (success-unit), \
              actual %s"
             frozen_claim_accept_id
             (Eval_reference.string_of_outcome outcome)));
  match List.rev !blockers with
  | [] -> ()
  | blockers ->
      assert_failure
        (Printf.sprintf "AdaBasic public D123 blockers (%d):\n%s"
           (List.length blockers)
           (String.concat "\n" blockers))

let suite =
  "adabasic-d123-public-routes"
  >::: [ "FC01 claim direct datum route" >:: test_fc01_claim_public_route;
         "FC01 port direct datum route" >:: test_fc01_port_public_route;
         "FC02 exact redeemer message and owner signer"
         >:: test_fc02_exact_message_and_signer_public_route;
         "FC03 general Boolean 2-of-3 signer tree"
         >:: test_fc03_boolean_two_of_three_public_route;
         "general Boolean signer tree is not a threshold recognizer"
         >:: test_general_boolean_non_threshold_tree;
         "FC04 MINTING authority and exact-one-mint"
         >:: test_fc04_minting_authority_public_route;
         "FC07 direct datum beneficiary signer"
         >:: test_fc07_datum_beneficiary_public_route;
         "all enrolled public-route blockers" >:: test_d123_public_route_blockers ]

let () = run_test_tt_main suite
