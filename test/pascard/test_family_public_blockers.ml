(* FE-only family public gates. Lane 88 r22: only the locked surface
   ships. Accept cases compile the enrolled locked-surface ports.
   FC02/FC04/FC05 pin the retired canonical route: the library route
   retires them with located 1:1 [PASC-SURFACE-RETIRED] and no
   artifact, and the public-profile CLI compile refuses nonzero with
   the structured retired JSON diagnostic (code PASC-SURFACE-RETIRED,
   span 1:1-1:2) and no artifacts. *)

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

(* Census identity as quoted 56-hex PaymentKeyHash consts. The frontend
   must not invent this mapping from a bare name. The ben/cust census
   identities now live in the enrolled locked ports (FAM-2 typed consts). *)
let owner_hex = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"

let pkh_const name hex =
  Printf.sprintf "const %s: PaymentKeyHash = \"%s\";" name hex

(* Locked-surface accept vectors: the enrolled b1 rewrite ports. Their
   frozen accept verdicts are pinned by the pairs-1a verdict battery. *)
let fc01_claim_bound =
  read_file
    (port_path "PASCARD_FC01_CLAIM"
       "examples/family/contracts/FC01-vesting/pascard/claim.pascard")

let fc01_port_bound =
  read_file
    (port_path "PASCARD_FC01_PORT"
       "examples/family/contracts/FC01-vesting/pascard/port.pascard")

let fc01_refund_bound =
  read_file
    (port_path "PASCARD_FC01_REFUND"
       "examples/family/contracts/FC01-vesting/pascard/refund.pascard")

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
  read_file
    (port_path "PASCARD_FC07_PORT"
       "examples/family/contracts/FC07-gift-simple/pascard/port.pascard")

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

(* Lane 88 r22: a non-locked source refuses at the library route
   with exactly the single located retirement diagnostic and no
   artifact. *)
let assert_source_retires ~label source =
  let out = Pascard.compile_source source in
  assert_equal ~msg:(label ^ ": no artifacts") None out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      out.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
    (List.hd errors).Diagnostic.code

let test_fc02_accepts _ =
  (* Lane 88 r22: the canonical FC02 twin retires at the library route
     (was an admission accepting the frozen vector while disarmed). *)
  assert_source_retires ~label:"FC02 bound" fc02_bound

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

(* Lane 88 r22: the public-profile CLI compile of a non-locked source
   refuses with the structured retired diagnostic — nonzero exit,
   empty stdout, no artifacts, and the JSON diagnostic carries
   [PASC-SURFACE-RETIRED] located at 1:1-1:2 (the public profile
   requires --family-diagnostic, so the plain located line never
   renders here; the library legs pin the message). *)
let assert_public_compile_retires ~label source_text =
  with_temp_dir label (fun root ->
      let output = paths root in
      let source_path = Filename.concat root (label ^ ".pascard") in
      write_text source_path source_text;
      let status = run_public_compile ~source:source_path output in
      assert_bool (label ^ " retired must refuse") (status <> 0);
      assert_equal ~msg:(label ^ " retired stdout is empty") ""
        (read_file output.stdout);
      List.iter
        (fun path ->
          assert_bool ("retired route did not publish " ^ path)
            (not (Sys.file_exists path)))
        (artifact_paths output);
      let stderr = read_file output.stderr in
      match Yojson.Safe.from_string stderr with
      | `Assoc fields -> (
          (match List.assoc_opt "code" fields with
          | Some (`String code) ->
              assert_equal ~msg:(label ^ " retired code")
                ~printer:(fun s -> s) "PASC-SURFACE-RETIRED" code
          | _ -> assert_failure (label ^ " retired diagnostic missing code"));
          match List.assoc_opt "span" fields with
          | Some (`Assoc span) ->
              let int_field name =
                match List.assoc_opt name span with
                | Some (`Int n) -> n
                | _ ->
                    assert_failure
                      (label ^ " retired span missing " ^ name)
              in
              assert_equal ~msg:(label ^ " retired line_start")
                ~printer:string_of_int 1 (int_field "line_start");
              assert_equal ~msg:(label ^ " retired column_start")
                ~printer:string_of_int 1 (int_field "column_start");
              assert_equal ~msg:(label ^ " retired line_end")
                ~printer:string_of_int 1 (int_field "line_end");
              assert_equal ~msg:(label ^ " retired column_end")
                ~printer:string_of_int 2 (int_field "column_end")
          | _ -> assert_failure (label ^ " retired diagnostic missing span"))
      | _ ->
          assert_failure
            (label ^ " retired compile must emit JSON on stderr, got: "
           ^ stderr))

let test_fc04_public_compile_profile _ =
  assert_public_compile_retires ~label:"FC04" fc04_local

let test_fc05_public_compile_profile _ =
  assert_public_compile_retires ~label:"FC05" fc05_local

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
         "FC02 port retires at the library route" >:: test_fc02_accepts;
         "FC07 port accepts fc07-accept" >:: test_fc07_accepts;
         "FC04 public compile pins retirement" >:: test_fc04_public_compile_profile;
         "FC05 public compile pins retirement" >:: test_fc05_public_compile_profile;
         "invalid public compile keeps structured diagnostics"
         >:: test_invalid_public_compile_keeps_structured_diagnostics ]

let () = run_test_tt_main suite
