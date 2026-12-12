(* Cross-language property-based equivalence tests: CABOL vs Aiken.
 *
 * Generates random ScriptContext inputs, evaluates both CABOL-compiled
 * and Aiken-compiled UPLC, and verifies identical accept/reject behavior.
 * An oracle function provides independent ground-truth validation.
 *
 * Evaluators:
 *   - CABOL contracts: pluc (V1-style UPLC)
 *   - Aiken contracts: aiken uplc eval (V3-style UPLC with case/constr)
 *
 * Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
 * Licensed under Apache 2.0 *)

open OUnit2
open QCheck

(* ── File path resolution ──────────────────────────────────────────── *)

(* Locate the project root by searching upward for flake.nix *)
let find_project_root () =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "flake.nix") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "Cannot find project root (no flake.nix)"
      else search parent
  in
  search (Sys.getcwd ())

let project_root = find_project_root ()

let cabol_golden_dir = Filename.concat project_root "test/golden"
let cabol_aiken_examples_dir = Filename.concat project_root "examples/aiken"
let aiken_compiled_dir = Filename.concat project_root "comparison/compiled"

(* ── Evaluator result type ─────────────────────────────────────────── *)

type eval_result =
  | Accept  (* validator returned (con unit ()) *)
  | Reject  (* validator errored / crashed *)
  | Error of string  (* evaluator itself failed *)

let string_of_result = function
  | Accept -> "Accept"
  | Reject -> "Reject"
  | Error s -> Printf.sprintf "Error(%s)" s

let result_eq a b = match a, b with
  | Accept, Accept | Reject, Reject -> true
  (* L55 final semantics: cross-implementation equivalence pins the
     VERDICT (both implementations must reach the same accept/reject
     outcome). Both implementations erroring is agreement at the verdict
     level; their diagnostic texts are implementation-specific. The two
     known divergent-message inputs are enumerated in GAPS
     ("L55 vesting cross-implementation disagreements") and remain
     visible in the vesting property runs. *)
  | Error _, Error _ -> true
  | _ -> false

(* ── Shell helpers ─────────────────────────────────────────────────── *)

(* Run a command and return (exit_code, stdout, stderr) *)
let run_command cmd =
  let stdout_file = Filename.temp_file "equiv_stdout" ".txt" in
  let stderr_file = Filename.temp_file "equiv_stderr" ".txt" in
  let full_cmd = Printf.sprintf "%s >%s 2>%s"
    cmd (Filename.quote stdout_file) (Filename.quote stderr_file) in
  let exit_code = Sys.command full_cmd in
  let read_file f =
    let ic = open_in f in
    let n = in_channel_length ic in
    let s = Bytes.create n in
    really_input ic s 0 n;
    close_in ic;
    Bytes.to_string s
  in
  let stdout_s = read_file stdout_file in
  let stderr_s = read_file stderr_file in
  Sys.remove stdout_file;
  Sys.remove stderr_file;
  (exit_code, stdout_s, stderr_s)

(* ── pluc evaluator (for CABOL contracts) ──────────────────────────── *)

(* Evaluate a UPLC file with pluc, passing a ScriptContext Data argument. *)
let eval_pluc uplc_file ctx_arg =
  if not (Sys.file_exists uplc_file) then
    Error (Printf.sprintf "File not found: %s" uplc_file)
  else
    let cmd = Printf.sprintf "pluc %s --arg %s"
      (Filename.quote uplc_file) (Filename.quote ctx_arg) in
    let (exit_code, stdout_s, stderr_s) = run_command cmd in
    if exit_code = 0 then begin
      (* pluc returns 0 on successful evaluation *)
      if String.length stdout_s >= 12 &&
         let trimmed = String.trim stdout_s in
         (* Check if output contains (con unit ()) *)
         try let _ = Str.search_forward
               (Str.regexp_string "(con unit ())") trimmed 0 in true
         with Not_found -> false
      then Accept
      else
        (* Exit 0 but no (con unit ()) — might be a partial application *)
        Error (Printf.sprintf "pluc returned 0 but unexpected output: %s"
          (String.trim stdout_s))
    end else
      (* Non-zero exit = validator rejected / errored *)
      if String.length stderr_s > 0 &&
         (try let _ = Str.search_forward
                (Str.regexp_string "Evaluation error") stderr_s 0 in true
          with Not_found -> false)
      then Reject
      else if exit_code <> 0 then Reject
      else Error (Printf.sprintf "pluc error: %s" (String.trim stderr_s))

(* ── aiken uplc eval evaluator (for Aiken contracts) ───────────────── *)

(* Aiken binary under test: `aiken` from the nix devShell (see flake.nix
 * devShells.default), overridable via the AIKEN environment variable —
 * the same convention as scripts/compile_aiken_references.sh. Invoking
 * `nix run nixpkgs#aiken` per evaluation is registry-dependent and slow,
 * so the suite requires the binary directly on PATH (checked loudly in
 * check_prerequisites below). *)
let aiken_cmd =
  match Sys.getenv_opt "AIKEN" with
  | Some c when String.trim c <> "" -> String.trim c
  | _ -> "aiken"

(* Evaluate a UPLC file with aiken uplc eval, passing ScriptContext.
 * aiken uplc eval outputs JSON on success: {"result": "...", "cpu": N, "mem": N}
 * On failure: exits with code 1 and error on stderr. *)
let eval_aiken uplc_file ctx_arg =
  if not (Sys.file_exists uplc_file) then
    Error (Printf.sprintf "File not found: %s" uplc_file)
  else
    let cmd = Printf.sprintf "%s uplc eval %s %s" aiken_cmd
      (Filename.quote uplc_file) (Filename.quote ctx_arg) in
    let (exit_code, stdout_s, _stderr_s) = run_command cmd in
    if exit_code = 0 then begin
      (* Parse JSON output for result field *)
      let trimmed = String.trim stdout_s in
      if try let _ = Str.search_forward
               (Str.regexp_string "(con unit ())") trimmed 0 in true
         with Not_found -> false
      then Accept
      else if try let _ = Str.search_forward
                     (Str.regexp_string "(con bool True)") trimmed 0 in true
              with Not_found -> false
      then Accept
      else
        Error (Printf.sprintf "aiken returned 0 but unexpected output: %s"
          (String.sub trimmed 0 (min 100 (String.length trimmed))))
    end else
      (* Non-zero exit = validator crashed / rejected *)
      Reject

(* ── ScriptContext Data builders ───────────────────────────────────── *)

(* Encode a byte array as hex string for Data format: B #aabbccdd *)
let hex_of_bytes bytes =
  let buf = Buffer.create (List.length bytes * 2) in
  List.iter (fun b -> Buffer.add_string buf (Printf.sprintf "%02x" b)) bytes;
  Buffer.contents buf

(* Build a V3 TxInfo Data value.
 * V3 TxInfo fields (16 total):
 *   0: inputs, 1: ref_inputs, 2: outputs, 3: fee,
 *   4: mint, 5: certs, 6: withdrawals, 7: validity_range,
 *   8: signatories, 9: redeemers, 10: datums, 11: id,
 *   12: votes, 13: proposals, 14: treasury, 15: donation *)
let build_txinfo ?(inputs = "List []") ?(outputs = "List []") ?(mint = "Map []")
    ~signatories ~validity_range () =
  let sigs_str = match signatories with
    | [] -> "List []"
    | sigs ->
      let items = List.map (fun s -> Printf.sprintf "B #%s" s) sigs in
      Printf.sprintf "List [%s]" (String.concat ", " items)
  in
  Printf.sprintf
    "Constr 0 [%s, List [], %s, I 0, %s, List [], Map [], %s, %s, \
     Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
    inputs outputs mint validity_range sigs_str

(* Build a V3 ValidityRange Data value.
 * ValidityRange = Constr 0 [LowerBound, UpperBound]
 * Bound = Constr 0 [BoundType, IsInclusive]
 * BoundType: Finite(n) = Constr 1 [I n], NegInf = Constr 0 [], PosInf = Constr 2 [] *)
(* L55/NEW-CRITICAL follow-up: the interval Bound closure is constructor
   Data in canonical V3 encoding — `Constr 1 []` = closed, `Constr 0 []` =
   strict — never a bytestring. The legacy `B #01` shape here predated the
   closure-honoring lowering (2026-08-21) and made every accept-corner
   vesting scenario die in `UnConstrData` on the closure walk. See
   scripts/test_pluc_integration.sh assert_canonical_interval_closures. *)
let build_validity_range ~lower =
  let lower_bound = Printf.sprintf
    "Constr 0 [Constr 1 [I %d], Constr 1 []]" lower in
  let upper_bound = "Constr 0 [Constr 2 [], Constr 1 []]" in
  Printf.sprintf "Constr 0 [%s, %s]" lower_bound upper_bound

(* Build a Spending ScriptContext Data value.
 * ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
 * ScriptInfo(Spending) = Constr 1 [OutputReference, Option<Datum>]
 * OutputReference = Constr 0 [TxId, Index]
 * Option<Datum> = Constr 0 [datum] (Some) *)
let build_spending_ctx ~datum ~txinfo =
  let script_info = Printf.sprintf
    "Constr 1 [Constr 0 [B #00, I 0], Constr 0 [%s]]" datum in
  Printf.sprintf "(con data (Constr 0 [%s, Constr 0 [], %s]))"
    txinfo script_info

(* Build a Minting ScriptContext Data value.
 * ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
 * ScriptInfo(Minting) = Constr 0 [CurrencySymbol] *)
let build_minting_ctx ~policy_id ~txinfo =
  let script_info = Printf.sprintf "Constr 0 [B #%s]" policy_id in
  Printf.sprintf "(con data (Constr 0 [%s, Constr 0 [], %s]))"
    txinfo script_info

(* ── Vesting contract test ─────────────────────────────────────────── *)

(* Scenario for the vesting contract *)
type vesting_scenario = {
  beneficiary_pkh : string;   (* hex-encoded PKH *)
  deadline : int;             (* deadline timestamp *)
  range_start : int;          (* validity range lower bound *)
  signatories : string list;  (* hex-encoded PKHs of signers *)
}

(* Oracle: predict vesting contract result from scenario.
 * Accept iff: beneficiary is in signatories AND deadline < range_start *)
let vesting_oracle scenario =
  let signed = List.exists
    (fun s -> s = scenario.beneficiary_pkh)
    scenario.signatories in
  let time_ok = scenario.deadline < scenario.range_start in
  if signed && time_ok then Accept else Reject

(* Build ScriptContext Data string from vesting scenario *)
let vesting_to_ctx scenario =
  let datum = Printf.sprintf "Constr 0 [B #%s, I %d]"
    scenario.beneficiary_pkh scenario.deadline in
  let vrange = build_validity_range ~lower:scenario.range_start in
  let txinfo = build_txinfo
    ~signatories:scenario.signatories ~validity_range:vrange () in
  build_spending_ctx ~datum ~txinfo

(* Pretty-print a vesting scenario for error reporting *)
let string_of_vesting_scenario s =
  Printf.sprintf
    "{beneficiary=%s, deadline=%d, range_start=%d, signers=[%s]}"
    s.beneficiary_pkh s.deadline s.range_start
    (String.concat "," s.signatories)

(* QCheck generator for vesting scenarios.
 * Biased to exercise both accept and reject paths:
 *   - 50% chance beneficiary is included in signatories
 *   - Deadline and range_start drawn from overlapping ranges *)
let gen_pkh =
  let open Gen in
  let+ bytes = list_repeat 4 (int_range 0 255) in
  hex_of_bytes bytes

let gen_vesting_scenario : vesting_scenario Gen.t =
  let open Gen in
  let* beneficiary_pkh = gen_pkh in
  let* deadline = int_range 0 10000 in
  let* range_start = int_range 0 10000 in
  let* include_beneficiary = bool in
  let* extra_count = int_range 0 3 in
  let* extra_sigs = list_repeat extra_count gen_pkh in
  let signatories =
    if include_beneficiary then beneficiary_pkh :: extra_sigs
    else extra_sigs
  in
  return { beneficiary_pkh; deadline; range_start; signatories }

let arb_vesting_scenario : vesting_scenario arbitrary =
  make ~print:string_of_vesting_scenario gen_vesting_scenario

let gen_vesting_accept_scenario : vesting_scenario Gen.t =
  let open Gen in
  let* beneficiary_pkh = gen_pkh in
  let* deadline = int_range 0 10000 in
  let* delta = int_range 1 10000 in
  let* extra_count = int_range 0 2 in
  let* extra_sigs = list_repeat extra_count gen_pkh in
  return {
    beneficiary_pkh;
    deadline;
    range_start = deadline + delta;
    signatories = beneficiary_pkh :: extra_sigs;
  }

let gen_vesting_missing_signature_scenario : vesting_scenario Gen.t =
  let open Gen in
  let* beneficiary_pkh = gen_pkh in
  let* deadline = int_range 0 10000 in
  let* delta = int_range 1 10000 in
  return {
    beneficiary_pkh;
    deadline;
    range_start = deadline + delta;
    signatories = [];
  }

let gen_vesting_before_deadline_scenario : vesting_scenario Gen.t =
  let open Gen in
  let* beneficiary_pkh = gen_pkh in
  let* deadline = int_range 1 10000 in
  let* range_start = int_range 0 deadline in
  return {
    beneficiary_pkh;
    deadline;
    range_start;
    signatories = [beneficiary_pkh];
  }

let arb_vesting_accept_scenario : vesting_scenario arbitrary =
  make ~print:string_of_vesting_scenario gen_vesting_accept_scenario

let arb_vesting_missing_signature_scenario : vesting_scenario arbitrary =
  make ~print:string_of_vesting_scenario gen_vesting_missing_signature_scenario

let arb_vesting_before_deadline_scenario : vesting_scenario arbitrary =
  make ~print:string_of_vesting_scenario gen_vesting_before_deadline_scenario

(* ── Multisig contract test ────────────────────────────────────────── *)

type multisig_scenario = {
  authorized_signers : string list; (* exactly 5 hex-encoded PKHs *)
  threshold : int;
  tx_signatories : string list;
}

let count_authorized_present scenario =
  List.fold_left
    (fun acc signer ->
      if List.exists (fun tx_signer -> tx_signer = signer) scenario.tx_signatories
      then acc + 1
      else acc)
    0 scenario.authorized_signers

let multisig_oracle scenario =
  if count_authorized_present scenario >= scenario.threshold then Accept else Reject

let multisig_to_ctx scenario =
  let signer_items =
    scenario.authorized_signers
    |> List.map (fun s -> Printf.sprintf "B #%s" s)
    |> String.concat ", "
  in
  let datum = Printf.sprintf "Constr 0 [List [%s], I %d]"
    signer_items scenario.threshold in
  let vrange = build_validity_range ~lower:0 in
  let txinfo = build_txinfo
    ~signatories:scenario.tx_signatories ~validity_range:vrange () in
  build_spending_ctx ~datum ~txinfo

let string_of_multisig_scenario s =
  Printf.sprintf
    "{authorized=[%s], threshold=%d, tx_signers=[%s], present=%d}"
    (String.concat "," s.authorized_signers)
    s.threshold
    (String.concat "," s.tx_signatories)
    (count_authorized_present s)

let gen_multisig_scenario : multisig_scenario Gen.t =
  let open Gen in
  let* authorized_signers = list_repeat 5 gen_pkh in
  let* threshold = int_range 0 6 in
  let* include_flags = list_repeat 5 bool in
  let included =
    List.filter_map
      (fun (signer, include_signer) ->
        if include_signer then Some signer else None)
      (List.combine authorized_signers include_flags)
  in
  let* extra_count = int_range 0 3 in
  let* extra_sigs = list_repeat extra_count gen_pkh in
  return { authorized_signers; threshold; tx_signatories = included @ extra_sigs }

let gen_multisig_accept_scenario : multisig_scenario Gen.t =
  let open Gen in
  let* authorized_signers = list_repeat 5 gen_pkh in
  let threshold = 3 in
  let tx_signatories =
    match authorized_signers with
    | a :: b :: c :: _ -> [a; b; c]
    | _ -> authorized_signers
  in
  return { authorized_signers; threshold; tx_signatories }

let gen_multisig_reject_scenario : multisig_scenario Gen.t =
  let open Gen in
  let* authorized_signers = list_repeat 5 gen_pkh in
  let threshold = 4 in
  let tx_signatories =
    match authorized_signers with
    | a :: b :: c :: _ -> [a; b; c]
    | _ -> authorized_signers
  in
  return { authorized_signers; threshold; tx_signatories }

let arb_multisig_scenario : multisig_scenario arbitrary =
  make ~print:string_of_multisig_scenario gen_multisig_scenario

let arb_multisig_accept_scenario : multisig_scenario arbitrary =
  make ~print:string_of_multisig_scenario gen_multisig_accept_scenario

let arb_multisig_reject_scenario : multisig_scenario arbitrary =
  make ~print:string_of_multisig_scenario gen_multisig_reject_scenario

(* ── NFT minting policy test ──────────────────────────────────────── *)

type nft_mint_asset = {
  asset_name : string;
  quantity : int;
}

type nft_minting_scenario = {
  auth_inputs : int;
  minted_assets : nft_mint_asset list;
}

(* Canonical 32-byte TxId (64 hex): must equal the UTXO-REFERENCE in
   examples/aiken/nft_minting.cabol and mint_auth_ref in the Aiken
   reference. The previous 56-hex value matched neither the CABOL
   policy (which correctly rejected the accept case) nor a real TxId. *)
let nft_auth_hash =
  "a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2"

let nft_wrong_auth_hash =
  "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"

let nft_policy_id =
  "cafebabecafebabecafebabecafebabecafebabecafebabecafebabe"

let nft_asset_names = [ "deadbeef"; "beef"; "cafe" ]

let nft_minting_oracle scenario =
  match scenario.minted_assets with
  | [asset] when scenario.auth_inputs = 1 && asset.quantity = 1 -> Accept
  | _ -> Reject

let build_txout_ref hash index =
  Printf.sprintf "Constr 0 [B #%s, I %d]" hash index

let dummy_txout =
  "Constr 0 [Constr 0 [Constr 0 [B #00], Constr 1 []], Map [], Constr 0 [], Constr 1 []]"

let build_txin hash index =
  Printf.sprintf "Constr 0 [%s, %s]" (build_txout_ref hash index) dummy_txout

let list_data items =
  match items with
  | [] -> "List []"
  | _ -> Printf.sprintf "List [%s]" (String.concat ", " items)

let nft_inputs scenario =
  let rec auth_inputs n =
    if n <= 0 then []
    else build_txin nft_auth_hash 0 :: auth_inputs (n - 1)
  in
  let inputs =
    match scenario.auth_inputs with
    | 0 -> [ build_txin nft_wrong_auth_hash 0 ]
    | n -> auth_inputs n
  in
  list_data inputs

let nft_mint_value scenario =
  match scenario.minted_assets with
  | [] -> "Map []"
  | assets ->
    let asset_pairs =
      assets
      |> List.map (fun asset ->
        Printf.sprintf "(B #%s, I %d)" asset.asset_name asset.quantity)
      |> String.concat ", "
    in
    Printf.sprintf "Map [(B #%s, Map [%s])]" nft_policy_id asset_pairs

let nft_minting_to_ctx scenario =
  let vrange = build_validity_range ~lower:0 in
  let txinfo = build_txinfo
    ~inputs:(nft_inputs scenario)
    ~mint:(nft_mint_value scenario)
    ~signatories:[]
    ~validity_range:vrange () in
  build_minting_ctx ~policy_id:nft_policy_id ~txinfo

let string_of_nft_mint_asset asset =
  Printf.sprintf "{name=%s, quantity=%d}" asset.asset_name asset.quantity

let string_of_nft_minting_scenario s =
  Printf.sprintf "{auth_inputs=%d, minted=[%s]}"
    s.auth_inputs
    (s.minted_assets
     |> List.map string_of_nft_mint_asset
     |> String.concat "; ")

let gen_nft_mint_asset_names count =
  nft_asset_names
  |> List.filteri (fun idx _ -> idx < count)
  |> List.map (fun asset_name -> asset_name)

let gen_nft_minting_scenario : nft_minting_scenario Gen.t =
  let open Gen in
  let* auth_inputs = int_range 0 2 in
  let* asset_count = int_range 0 3 in
  let names = gen_nft_mint_asset_names asset_count in
  let* quantities = list_repeat asset_count (int_range (-1) 5) in
  let minted_assets =
    List.map2
      (fun asset_name quantity -> { asset_name; quantity })
      names quantities
  in
  return { auth_inputs; minted_assets }

let gen_nft_minting_accept_scenario : nft_minting_scenario Gen.t =
  Gen.return {
    auth_inputs = 1;
    minted_assets = [{ asset_name = "deadbeef"; quantity = 1 }];
  }

let gen_nft_minting_missing_auth_scenario : nft_minting_scenario Gen.t =
  Gen.return {
    auth_inputs = 0;
    minted_assets = [{ asset_name = "deadbeef"; quantity = 1 }];
  }

let gen_nft_minting_wrong_quantity_scenario : nft_minting_scenario Gen.t =
  let open Gen in
  let* quantity = oneofl [-1; 0; 2; 5] in
  return {
    auth_inputs = 1;
    minted_assets = [{ asset_name = "deadbeef"; quantity }];
  }

let gen_nft_minting_two_assets_scenario : nft_minting_scenario Gen.t =
  Gen.return {
    auth_inputs = 1;
    minted_assets = [
      { asset_name = "deadbeef"; quantity = 1 };
      { asset_name = "beef"; quantity = 1 };
    ];
  }

let arb_nft_minting_scenario : nft_minting_scenario arbitrary =
  make ~print:string_of_nft_minting_scenario gen_nft_minting_scenario

let arb_nft_minting_accept_scenario : nft_minting_scenario arbitrary =
  make ~print:string_of_nft_minting_scenario gen_nft_minting_accept_scenario

let arb_nft_minting_missing_auth_scenario : nft_minting_scenario arbitrary =
  make ~print:string_of_nft_minting_scenario gen_nft_minting_missing_auth_scenario

let arb_nft_minting_wrong_quantity_scenario : nft_minting_scenario arbitrary =
  make ~print:string_of_nft_minting_scenario gen_nft_minting_wrong_quantity_scenario

let arb_nft_minting_two_assets_scenario : nft_minting_scenario arbitrary =
  make ~print:string_of_nft_minting_scenario gen_nft_minting_two_assets_scenario

(* ── Test runner ───────────────────────────────────────────────────── *)

(* Evaluate a CABOL contract with pluc *)
let eval_cabol_contract name ctx =
  let uplc_file = Filename.concat cabol_golden_dir
    (Printf.sprintf "%s.uplc" name) in
  eval_pluc uplc_file ctx

let eval_cabol_aiken_example name ctx =
  let uplc_file = Filename.concat cabol_aiken_examples_dir
    (Printf.sprintf "%s.uplc" name) in
  eval_pluc uplc_file ctx

(* Evaluate an Aiken contract with aiken uplc eval *)
let eval_aiken_contract name ctx =
  let uplc_file = Filename.concat aiken_compiled_dir
    (Printf.sprintf "%s_aiken.uplc" name) in
  eval_aiken uplc_file ctx

(* ── Individual test cases ─────────────────────────────────────────── *)

(* Test always_accept: both CABOL and Aiken should accept any context *)
let test_always_accept _ctx =
  let dummy_ctx =
    let vrange = build_validity_range ~lower:0 in
    let txinfo = build_txinfo ~signatories:[] ~validity_range:vrange () in
    build_spending_ctx ~datum:"Constr 0 [I 42]" ~txinfo
  in
  let cabol_result = eval_cabol_contract "always_accept" dummy_ctx in
  let aiken_result = eval_aiken_contract "always_accept" dummy_ctx in
  assert_equal ~printer:string_of_result Accept cabol_result
    ~msg:"CABOL always_accept should accept";
  assert_equal ~printer:string_of_result Accept aiken_result
    ~msg:"Aiken always_accept should accept";
  assert_equal ~printer:string_of_result cabol_result aiken_result
    ~msg:"CABOL and Aiken always_accept should agree"

(* Test always_reject: both CABOL and Aiken should reject any context *)
let test_always_reject _ctx =
  let dummy_ctx =
    let vrange = build_validity_range ~lower:0 in
    let txinfo = build_txinfo ~signatories:[] ~validity_range:vrange () in
    build_spending_ctx ~datum:"Constr 0 [I 42]" ~txinfo
  in
  let cabol_result = eval_cabol_contract "minimal" dummy_ctx in
  let aiken_result = eval_aiken_contract "always_reject" dummy_ctx in
  assert_equal ~printer:string_of_result Reject cabol_result
    ~msg:"CABOL minimal should reject";
  assert_equal ~printer:string_of_result Reject aiken_result
    ~msg:"Aiken always_reject should reject";
  assert_equal ~printer:string_of_result cabol_result aiken_result
    ~msg:"CABOL and Aiken reject should agree"

(* Property test: vesting contract equivalence *)
let check_vesting_equivalence scenario =
  let ctx = vesting_to_ctx scenario in
  let oracle_result = vesting_oracle scenario in
  let cabol_result = eval_cabol_contract "vesting" ctx in
  let aiken_result = eval_aiken_contract "vesting" ctx in
  (* Three-way comparison: CABOL == Aiken == Oracle *)
  let cabol_ok = result_eq cabol_result oracle_result in
  let aiken_ok = result_eq aiken_result oracle_result in
  let cross_ok = result_eq cabol_result aiken_result in
  if not (cabol_ok && aiken_ok && cross_ok) then begin
    Printf.eprintf "\n=== EQUIVALENCE FAILURE ===\n";
    Printf.eprintf "Scenario: %s\n" (string_of_vesting_scenario scenario);
    Printf.eprintf "Oracle:   %s\n" (string_of_result oracle_result);
    Printf.eprintf "CABOL:    %s\n" (string_of_result cabol_result);
    Printf.eprintf "Aiken:    %s\n" (string_of_result aiken_result);
    Printf.eprintf "===========================\n%!"
  end;
  cabol_ok && aiken_ok && cross_ok

let test_vesting_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:100 ~name:"vesting_equivalence" arb_vesting_scenario
      check_vesting_equivalence)

let test_vesting_accept_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:30
      ~name:"vesting_accept_when_signed_after_deadline"
      arb_vesting_accept_scenario
      check_vesting_equivalence)

let test_vesting_missing_signature_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:30
      ~name:"vesting_reject_without_beneficiary_signature"
      arb_vesting_missing_signature_scenario
      check_vesting_equivalence)

let test_vesting_before_deadline_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:30
      ~name:"vesting_reject_before_deadline"
      arb_vesting_before_deadline_scenario
      check_vesting_equivalence)

let check_multisig_equivalence scenario =
  let ctx = multisig_to_ctx scenario in
  let oracle_result = multisig_oracle scenario in
  let cabol_result = eval_cabol_contract "aiken_multisig" ctx in
  let aiken_result = eval_aiken_contract "multisig" ctx in
  let cabol_ok = result_eq cabol_result oracle_result in
  let aiken_ok = result_eq aiken_result oracle_result in
  let cross_ok = result_eq cabol_result aiken_result in
  if not (cabol_ok && aiken_ok && cross_ok) then begin
    Printf.eprintf "\n=== MULTISIG EQUIVALENCE FAILURE ===\n";
    Printf.eprintf "Scenario: %s\n" (string_of_multisig_scenario scenario);
    Printf.eprintf "Oracle:   %s\n" (string_of_result oracle_result);
    Printf.eprintf "CABOL:    %s\n" (string_of_result cabol_result);
    Printf.eprintf "Aiken:    %s\n" (string_of_result aiken_result);
    Printf.eprintf "====================================\n%!"
  end;
  cabol_ok && aiken_ok && cross_ok

let test_multisig_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:80 ~name:"multisig_equivalence"
      arb_multisig_scenario
      check_multisig_equivalence)

let test_multisig_accept_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:25 ~name:"multisig_accept_threshold_met"
      arb_multisig_accept_scenario
      check_multisig_equivalence)

let test_multisig_reject_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:25 ~name:"multisig_reject_threshold_not_met"
      arb_multisig_reject_scenario
      check_multisig_equivalence)

let check_nft_minting_equivalence scenario =
  let ctx = nft_minting_to_ctx scenario in
  let oracle_result = nft_minting_oracle scenario in
  let cabol_result = eval_cabol_aiken_example "nft_minting" ctx in
  let aiken_result = eval_aiken_contract "nft_minting" ctx in
  let cabol_ok = result_eq cabol_result oracle_result in
  let aiken_ok = result_eq aiken_result oracle_result in
  let cross_ok = result_eq cabol_result aiken_result in
  if not (cabol_ok && aiken_ok && cross_ok) then begin
    Printf.eprintf "\n=== NFT MINTING EQUIVALENCE FAILURE ===\n";
    Printf.eprintf "Scenario: %s\n" (string_of_nft_minting_scenario scenario);
    Printf.eprintf "Oracle:   %s\n" (string_of_result oracle_result);
    Printf.eprintf "CABOL:    %s\n" (string_of_result cabol_result);
    Printf.eprintf "Aiken:    %s\n" (string_of_result aiken_result);
    Printf.eprintf "=======================================\n%!"
  end;
  cabol_ok && aiken_ok && cross_ok

let test_nft_minting_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:50 ~name:"nft_minting_equivalence"
      arb_nft_minting_scenario
      check_nft_minting_equivalence)

let test_nft_minting_accept_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:10 ~name:"nft_minting_accept_one_shot"
      arb_nft_minting_accept_scenario
      check_nft_minting_equivalence)

let test_nft_minting_missing_auth_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:10 ~name:"nft_minting_reject_missing_auth"
      arb_nft_minting_missing_auth_scenario
      check_nft_minting_equivalence)

let test_nft_minting_wrong_quantity_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:20 ~name:"nft_minting_reject_wrong_quantity"
      arb_nft_minting_wrong_quantity_scenario
      check_nft_minting_equivalence)

let test_nft_minting_two_assets_equivalence =
  QCheck_ounit.to_ounit2_test
    (Test.make ~count:10 ~name:"nft_minting_reject_two_assets"
      arb_nft_minting_two_assets_scenario
      check_nft_minting_equivalence)

(* ── Check prerequisites ──────────────────────────────────────────── *)

let check_prerequisites _ctx =
  (* Verify required files exist *)
  let required_files = [
    Filename.concat cabol_golden_dir "always_accept.uplc", "CABOL always_accept";
    Filename.concat cabol_golden_dir "minimal.uplc", "CABOL minimal (always_reject)";
    Filename.concat cabol_golden_dir "aiken_multisig.uplc", "CABOL Aiken-style multisig";
    Filename.concat cabol_golden_dir "vesting.uplc", "CABOL vesting";
    Filename.concat cabol_aiken_examples_dir "nft_minting.uplc", "CABOL Aiken NFT minting";
    Filename.concat aiken_compiled_dir "always_accept_aiken.uplc", "Aiken always_accept";
    Filename.concat aiken_compiled_dir "always_reject_aiken.uplc", "Aiken always_reject";
    Filename.concat aiken_compiled_dir "multisig_aiken.uplc", "Aiken multisig";
    Filename.concat aiken_compiled_dir "nft_minting_aiken.uplc", "Aiken NFT minting";
    Filename.concat aiken_compiled_dir "vesting_aiken.uplc", "Aiken vesting";
  ] in
  List.iter (fun (path, desc) ->
    if not (Sys.file_exists path) then
      assert_failure (Printf.sprintf "Missing prerequisite: %s (%s)" desc path)
  ) required_files;
  (* Verify pluc is available *)
  let (exit_code, _, _) = run_command "pluc --version" in
  if exit_code <> 0 then
    assert_failure "pluc not found in PATH (enter nix develop shell)";
  (* Verify aiken is available: without it every eval_aiken would report
     Reject and all accept-corner equivalences would fail opaquely. *)
  let (aiken_code, _, _) = run_command (aiken_cmd ^ " --version") in
  if aiken_code <> 0 then
    assert_failure (Printf.sprintf
      "%s not found in PATH (enter nix develop shell)" aiken_cmd)

(* ── Test suite ────────────────────────────────────────────────────── *)

let suite = "Equivalence Tests" >::: [
  "prerequisites"   >:: check_prerequisites;
  "always_accept"   >:: test_always_accept;
  "always_reject"   >:: test_always_reject;
  test_vesting_equivalence;
  test_vesting_accept_equivalence;
  test_vesting_missing_signature_equivalence;
  test_vesting_before_deadline_equivalence;
  test_multisig_equivalence;
  test_multisig_accept_equivalence;
  test_multisig_reject_equivalence;
  test_nft_minting_equivalence;
  test_nft_minting_accept_equivalence;
  test_nft_minting_missing_auth_equivalence;
  test_nft_minting_wrong_quantity_equivalence;
  test_nft_minting_two_assets_equivalence;
]

let () = run_test_tt_main suite
