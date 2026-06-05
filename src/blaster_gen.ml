(** Blaster project generation for CABOL theorem annotations. *)

open Cabol_common.Ast

let rec ensure_dir dir =
  if Sys.file_exists dir then begin
    if not (Sys.is_directory dir) then
      failwith (Printf.sprintf "%s exists but is not a directory" dir)
  end else begin
    let parent = Filename.dirname dir in
    if parent <> dir && parent <> "." then ensure_dir parent;
    Sys.mkdir dir 0o755
  end

let write_text_file path content =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let write_binary_file path bytes =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_bytes oc bytes)

let sanitize_lean_name s =
  let b = Buffer.create (String.length s) in
  String.iteri
    (fun i c ->
      let ok =
        (c >= 'A' && c <= 'Z')
        || (c >= 'a' && c <= 'z')
        || (c >= '0' && c <= '9')
        || c = '_'
      in
      let c = if ok then c else '_' in
      if i = 0 && c >= '0' && c <= '9' then Buffer.add_char b '_';
      Buffer.add_char b c)
    s;
  let out = Buffer.contents b in
  if out = "" then "cabol_contract" else out

let lower_lean_name s = sanitize_lean_name (String.lowercase_ascii s)

let show_script_purpose = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

let lean_input_constructor = function
  | Spending -> "spendingInputs"
  | Minting -> "mintingInputs"
  | Certifying -> "certifyingInputs"
  | Rewarding -> "rewardingInputs"
  | Voting -> "votingInputs"
  | Proposing -> "proposingInputs"

let lean_input_type = function
  | Spending -> "SpendingInput"
  | Minting -> "MintingInput"
  | Certifying -> "CertifyingInput"
  | Rewarding -> "RewardingInput"
  | Voting -> "VotingInput"
  | Proposing -> "ProposingInput"

let lean_valid_context = function
  | Spending -> "validSpendingContext"
  | Minting -> "validMintingContext"
  | Certifying -> "validCertifyingContext"
  | Rewarding -> "validRewardingContext"
  | Voting -> "validVotingContext"
  | Proposing -> "validProposingContext"

let rec show_operand = function
  | OpIdentifier id -> id
  | OpQualified (field, record) -> Printf.sprintf "%s OF %s" field record
  | OpQualifiedMulti (field, records) ->
      Printf.sprintf "%s OF %s" field (String.concat " OF " records)
  | OpLiteral lit -> Printf.sprintf "%S" lit
  | OpInteger n -> string_of_int n
  | OpBool true -> "TRUE"
  | OpBool false -> "FALSE"
  | OpArrayAccess (arr, indices) ->
      Printf.sprintf "%s(%s)" arr
        (String.concat ", " (List.map show_operand indices))
  | OpQualifiedArray (field, record, indices) ->
      Printf.sprintf "%s OF %s(%s)" field record
        (String.concat ", " (List.map show_operand indices))
  | OpFunctionCall (name, args) ->
      Printf.sprintf "FUNCTION %s(%s)" name
        (String.concat ", " (List.map show_operand args))

let show_predicate = function
  | BlasterTransactionSignedBy id ->
      Printf.sprintf "TRANSACTION SIGNED BY %s" id
  | BlasterValidityRangeStartAfter id ->
      Printf.sprintf "VALIDITY-RANGE START IS AFTER %s" id
  | BlasterInputsContainCount (id, expected) ->
      Printf.sprintf "INPUTS CONTAIN %s COUNT %s" id (show_operand expected)
  | BlasterMintCurrentPolicyAssetCount expected ->
      Printf.sprintf "MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT %s"
        (show_operand expected)
  | BlasterMintCurrentPolicyTotalQuantity expected ->
      Printf.sprintf "MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY %s"
        (show_operand expected)

let show_conclusion = function
  | BlasterAcceptsImplies predicates ->
      Printf.sprintf "SCRIPT ACCEPTS THEN %s"
        (String.concat " AND " (List.map show_predicate predicates))

let theorem_comment contract_purpose applied_name theorem =
  let purpose = Option.value theorem.theorem_purpose ~default:contract_purpose in
  let theorem_name = lower_lean_name theorem.theorem_name in
  let valid_context =
    if theorem.assume_valid_context then
      Printf.sprintf "    %s input ->\n" (lean_valid_context purpose)
    else
      ""
  in
  Printf.sprintf
    {|/--
CABOL theorem `%s`.

Source-level statement:
  %s

The executable theorem is emitted as a scaffold until the exact
CardanoLedgerApiBlaster predicate lowering is pinned. The intended shape is:

```lean
theorem %s :
  ∀ (input : %s),
%s    isSuccessful (%s.prop input) ->
    -- generated predicate conjunction goes here
    True := by
  blaster
```
-/
def %s_cabol_statement : String :=
  %S
|}
    theorem.theorem_name
    (show_conclusion theorem.conclusion)
    theorem_name
    (lean_input_type purpose)
    valid_context
    applied_name
    theorem_name
    (show_conclusion theorem.conclusion)

let lakefile =
  {|import Lake
open Lake DSL

package «cabol_blaster» where

require PlutusCore from git
  "https://github.com/input-output-hk/PlutusCoreBlaster" @ "main"
require «CardanoLedgerApi» from git
  "https://github.com/input-output-hk/CardanoLedgerApiBlaster" @ "main"
require Blaster from git
  "https://github.com/input-output-hk/Lean-blaster" @ "main"

@[default_target]
lean_lib «CabolBlaster» where
|}

let lean_source ~program ~artifact_hex =
  let contract_id = program.identification.node.contract_id in
  let contract_purpose = program.identification.node.script_purpose in
  let validator_name = lower_lean_name contract_id ^ "Validator" in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  let input_constructor = lean_input_constructor contract_purpose in
  let theorem_text =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
      theorem_comment contract_purpose applied_name theorem.node)
    |> String.concat "\n"
  in
  Printf.sprintf
    {|import Blaster
import PlutusCore.UPLC
import CardanoLedgerApi.V3

open CardanoLedgerApi.V3

#import_uplc %s PlutusV3 single_cbor_hex %S

#prep_uplc %s %s %s 10000

%s
|}
    validator_name
    artifact_hex
    applied_name
    validator_name
    input_constructor
    theorem_text

let manifest_json ~program ~uplc_file ~flat_file ~cbor_file =
  let theorem_names =
    program.verification.node.blaster_theorems
    |> List.map (fun t -> t.node.theorem_name)
  in
  let quoted xs =
    xs
    |> List.map (Printf.sprintf "%S")
    |> String.concat ", "
  in
  Printf.sprintf
    {|{
  "contract": %S,
  "purpose": %S,
  "artifacts": {
    "uplc": %S,
    "flat": %S,
    "singleCborHex": %S
  },
  "theorems": [%s]
}
|}
    program.identification.node.contract_id
    (show_script_purpose program.identification.node.script_purpose)
    uplc_file
    flat_file
    cbor_file
    (quoted theorem_names)

let hex_of_bytes bytes =
  let hex = Buffer.create (Bytes.length bytes * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents hex

let single_cbor_wrap_hex flat_bytes =
  let inner = Buffer.create (Bytes.length flat_bytes + 8) in
  Cabol_common.Cip57.cbor_bs_header inner (Bytes.length flat_bytes);
  Buffer.add_bytes inner flat_bytes;
  Buffer.to_bytes inner |> hex_of_bytes

let generate ~program ~uplc_text ~flat_bytes ~output_dir =
  if program.verification.node.blaster_theorems = [] then
    ()
  else begin
    ensure_dir output_dir;
    let artifacts_dir = Filename.concat output_dir "artifacts" in
    let lean_dir = Filename.concat output_dir "CabolBlaster" in
    ensure_dir artifacts_dir;
    ensure_dir lean_dir;

    let base = lower_lean_name program.identification.node.contract_id in
    let uplc_name = base ^ ".uplc" in
    let flat_name = base ^ ".flat" in
    let cbor_name = base ^ ".single-cbor.hex" in
    let uplc_path = Filename.concat artifacts_dir uplc_name in
    let flat_path = Filename.concat artifacts_dir flat_name in
    let cbor_path = Filename.concat artifacts_dir cbor_name in
    let cbor_hex = single_cbor_wrap_hex flat_bytes in

    write_text_file (Filename.concat output_dir "lakefile.lean") lakefile;
    write_text_file (Filename.concat output_dir "lean-toolchain")
      "leanprover/lean4:v4.24.0\n";
    write_text_file uplc_path uplc_text;
    write_binary_file flat_path flat_bytes;
    write_text_file cbor_path (cbor_hex ^ "\n");
    write_text_file
      (Filename.concat lean_dir "Theorems.lean")
      (lean_source ~program ~artifact_hex:("artifacts/" ^ cbor_name));
    write_text_file
      (Filename.concat output_dir "manifest.json")
      (manifest_json ~program ~uplc_file:("artifacts/" ^ uplc_name)
         ~flat_file:("artifacts/" ^ flat_name)
         ~cbor_file:("artifacts/" ^ cbor_name))
  end
