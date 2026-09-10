(* FE-only family public gates.
   Accept cases compile test-local sources with explicit typed
   PaymentKeyHash consts (no implicit name hashing, no enrolled-source
   assertions). FC04/FC05 public-profile compiles must write empty stderr
   and a real non-stub CIP-57 blueprint. *)

open OUnit2
open Cabol_pascard
open Cabol_backend

let read_file path = In_channel.with_open_text path In_channel.input_all

let write_text path text =
  Out_channel.with_open_bin path (fun channel -> output_string channel text)

let port_path env_var rel =
  match Sys.getenv_opt env_var with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let frozen_path =
  port_path "PASCARD_FROZEN_SEMANTIC"
    "test/family/frozen_semantic_cases.json"

(* Census identities as quoted 56-hex PaymentKeyHash consts. The frontend
   must not invent this mapping from a bare name. *)
let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let cust_hex = "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"
let owner_hex = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"

let pkh_const name hex =
  Printf.sprintf "const %s: PaymentKeyHash = \"%s\";" name hex

let fc01_claim_bound =
  Printf.sprintf
    {|program FamilyVestingClaim;
params Context
%s
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(1000);
  accept
end.
|}
    (pkh_const "ben" ben_hex)

let fc01_port_bound =
  Printf.sprintf
    {|program FamilyVesting;
params Context
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
%s
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.
|}
    (pkh_const "ben" ben_hex)

let fc01_refund_bound =
  Printf.sprintf
    {|program FamilyVestingRefund;
params Context
%s
begin
  require Context.Tx.SignedBy(cust);
  accept
end.
|}
    (pkh_const "cust" cust_hex)

let fc02_bound =
  Printf.sprintf
    {|program FamilyHelloOwner;
params Context
%s
begin
  require Context.Redeemer.Message("Hello, World!");
  require Context.Tx.SignedBy(owner);
  accept
end.
|}
    (pkh_const "owner" owner_hex)

let fc07_bound =
  Printf.sprintf
    {|program FamilyGiftSimple;
params Context
%s
begin
  require Context.Tx.SignedBy(ben);
  accept
end.
|}
    (pkh_const "ben" ben_hex)

let fc04_local =
  {|program FamilyOneShotMint;
params Context
purpose minting
begin
  require Context.Tx.AuthoritySpent("1111111111111111111111111111111111111111111111111111111111111111", 0);
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let fc05_local =
  {|program VaultClaimCancelV2;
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
end.
|}

let compile_source_ok ~label source =
  let out = Pascard.compile_source source in
  match out.Compile.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "%s: no artifact: %s" label
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some arts ->
      assert_bool (label ^ " is residual")
        (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
      arts

let load_frozen () = Family_frozen_data.load frozen_path

let require_case frozen id =
  match
    List.find_opt
      (fun (c : Family_frozen_data.frozen_case) -> String.equal c.id id)
      (frozen.Family_frozen_data.semantic_cases
     @ frozen.Family_frozen_data.abi_cases)
  with
  | Some case -> case
  | None -> assert_failure ("frozen corpus has no case " ^ id)

let eval_accept arts (case : Family_frozen_data.frozen_case) =
  assert_equal ~msg:(case.id ^ " frozen expected") "success-unit" case.expected;
  let outcome = Eval_reference.evaluate_validator_with_data arts case.input in
  if not (Eval_reference.is_unit_success outcome) then
    Printf.eprintf "FAIL %s → %s (want accept)\n%!" case.id
      (Eval_reference.string_of_outcome outcome);
  assert_bool
    (Printf.sprintf "%s accepts on exact frozen bytes" case.id)
    (Eval_reference.is_unit_success outcome)

let test_fc01_claim_accepts _ =
  eval_accept
    (compile_source_ok ~label:"FC01 claim bound" fc01_claim_bound)
    (require_case (load_frozen ()) "fc01-claim-accept")

let test_fc01_port_accepts_claim _ =
  eval_accept
    (compile_source_ok ~label:"FC01 port bound" fc01_port_bound)
    (require_case (load_frozen ()) "fc01-claim-accept")

let test_fc01_refund_accepts _ =
  eval_accept
    (compile_source_ok ~label:"FC01 refund bound" fc01_refund_bound)
    (require_case (load_frozen ()) "fc01-refund-accept")

let test_fc02_accepts _ =
  eval_accept
    (compile_source_ok ~label:"FC02 bound" fc02_bound)
    (require_case (load_frozen ()) "fc02-accept")

let test_fc07_accepts _ =
  eval_accept
    (compile_source_ok ~label:"FC07 bound" fc07_bound)
    (require_case (load_frozen ()) "fc07-accept")

let cli_path () =
  match Sys.getenv_opt "PASCARD_INSTALLED_CLI" with
  | Some path -> path
  | None -> (
      match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
      | Some path -> path
      | None -> failwith "PASCARD_PUBLIC_CLI is not set")

type paths = {
  pretty : string;
  compact : string;
  source_map : string;
  fingerprint : string;
  blueprint : string;
  stdout : string;
  stderr : string;
}

let paths root =
  { pretty = Filename.concat root "out.uplc";
    compact = Filename.concat root "out.compact.uplc";
    source_map = Filename.concat root "out.uplc.map";
    fingerprint = Filename.concat root "out.fingerprint";
    blueprint = Filename.concat root "out.blueprint";
    stdout = Filename.concat root "stdout";
    stderr = Filename.concat root "stderr" }

let remove_path path =
  if Sys.file_exists path then
    if Sys.is_directory path then Unix.rmdir path else Sys.remove path

let with_temp_dir label f =
  let path = Filename.temp_file ("pascard_" ^ label ^ "_") "" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name -> remove_path (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path)
    (fun () -> f path)

let quote = Filename.quote

let run_public_compile ~source output =
  let command =
    Printf.sprintf
      "%s compile --family-diagnostic --source %s --out %s --compact-out %s \
       --map %s --fingerprint %s --blueprint %s >%s 2>%s"
      (quote (cli_path ())) (quote source) (quote output.pretty)
      (quote output.compact) (quote output.source_map)
      (quote output.fingerprint) (quote output.blueprint)
      (quote output.stdout) (quote output.stderr)
  in
  Sys.command command

let artifact_paths output =
  [ output.pretty; output.compact; output.source_map; output.fingerprint;
    output.blueprint ]

let assert_nonempty label path =
  assert_bool (label ^ " exists") (Sys.file_exists path);
  assert_bool (label ^ " is a regular file") (not (Sys.is_directory path));
  assert_bool (label ^ " is nonempty") ((Unix.stat path).Unix.st_size > 0)

let json_file path = Yojson.Safe.from_file path

let assert_public_compile_profile ~label source_text =
  with_temp_dir label (fun root ->
      let output = paths root in
      let source_path = Filename.concat root (label ^ ".pascard") in
      write_text source_path source_text;
      let status = run_public_compile ~source:source_path output in
      let stderr = read_file output.stderr in
      let stdout = read_file output.stdout in
      if status <> 0 || stderr <> "" then
        Printf.eprintf "FAIL %s compile status=%d stdout=%S stderr=%S\n%!"
          label status stdout stderr;
      assert_equal ~printer:string_of_int ~msg:(label ^ " exit") 0 status;
      assert_equal ~msg:(label ^ " stdout is empty") "" stdout;
      assert_equal ~msg:(label ^ " stderr is empty") "" stderr;
      List.iter2 assert_nonempty
        [ "pretty"; "compact"; "map"; "fingerprint"; "blueprint" ]
        (artifact_paths output);
      let fingerprint = String.trim (read_file output.fingerprint) in
      assert_bool (label ^ " fingerprint is nonempty") (fingerprint <> "");
      match json_file output.blueprint with
      | `Assoc fields ->
          assert_equal ~msg:(label ^ " blueprint fingerprint")
            (Some (`String fingerprint))
            (List.assoc_opt "buildFingerprint" fields);
          assert_equal ~msg:(label ^ " blueprint is not a stub")
            (Some (`Bool false))
            (List.assoc_opt "pascardStub" fields);
          (match List.assoc_opt "validators" fields with
          | Some (`List [ `Assoc validator ]) -> (
              match List.assoc_opt "compiledCode" validator with
              | Some (`String compiled) ->
                  assert_bool (label ^ " compiledCode is nonempty")
                    (compiled <> "")
              | _ -> assert_failure (label ^ " blueprint compiledCode is absent"))
          | _ -> assert_failure (label ^ " blueprint must contain one validator"))
      | _ -> assert_failure (label ^ " blueprint root must be an object"))

let test_fc04_public_compile_profile _ =
  assert_public_compile_profile ~label:"FC04" fc04_local

let test_fc05_public_compile_profile _ =
  assert_public_compile_profile ~label:"FC05" fc05_local

let test_invalid_public_compile_keeps_structured_diagnostics _ =
  with_temp_dir "public_invalid" (fun root ->
      let output = paths root in
      let source_path = Filename.concat root "invalid.pascard" in
      write_text source_path (fc04_local ^ "\n@@@\n");
      let status = run_public_compile ~source:source_path output in
      assert_equal ~printer:string_of_int ~msg:"invalid exit" 2 status;
      assert_equal ~msg:"invalid stdout is empty" "" (read_file output.stdout);
      List.iter
        (fun path ->
          assert_bool ("invalid route did not publish " ^ path)
            (not (Sys.file_exists path)))
        (artifact_paths output);
      match Yojson.Safe.from_string (read_file output.stderr) with
      | `Assoc fields ->
          assert_equal ~msg:"closed diagnostic keys"
            [ "code"; "schema"; "span" ]
            (List.map fst fields |> List.sort String.compare);
          assert_equal (Some (`String "cabol.family.diagnostic/v1"))
            (List.assoc_opt "schema" fields);
          (match List.assoc_opt "code" fields with
          | Some (`String code) ->
              assert_bool "structured diagnostic code is nonempty" (code <> "")
          | _ -> assert_failure "structured diagnostic missing code")
      | _ -> assert_failure "invalid public compile must emit JSON on stderr")

let suite =
  "pascard-family-public-blockers"
  >::: [ "FC01 claim accepts fc01-claim-accept" >:: test_fc01_claim_accepts;
         "FC01 port accepts fc01-claim-accept" >:: test_fc01_port_accepts_claim;
         "FC01 refund accepts fc01-refund-accept" >:: test_fc01_refund_accepts;
         "FC02 port accepts fc02-accept" >:: test_fc02_accepts;
         "FC07 port accepts fc07-accept" >:: test_fc07_accepts;
         "FC04 public compile empty stderr and real blueprint"
         >:: test_fc04_public_compile_profile;
         "FC05 public compile empty stderr and real blueprint"
         >:: test_fc05_public_compile_profile;
         "invalid public compile keeps structured diagnostics"
         >:: test_invalid_public_compile_keeps_structured_diagnostics ]

let () = run_test_tt_main suite
