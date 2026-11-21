(* Enrolled PasCard walks read the whole list. A transaction is not rejected
   because a signatory, output, input, or minting-policy list is long.
   Limit removal, 2026-10-14.

   Proved on the retained artifact from the shipped public route:

   - a required signer last among 9, or first with eight fillers, accepts;
     the same list without that signer rejects;
   - a required payment in output 9 accepts; nine outputs without it reject;
   - an authority input last among 65 accepts; a missing authority rejects;
   - the current policy last among 65 accepts; two tokens or quantity two
     still reject;
   - FC03 with no `bounded` reads every signer: two authorized keys accept
     at the end of 9, and one authorized key rejects. `bounded 0` is
     PASC-P5-E010. `bounded 9` compiles;
   - FC00 still has no variable walk;
   - a purpose mutation still fails with an owned located diagnostic
     (locked ports: purpose line refused at parse, unknown script type
     refused at unit resolution; the locked surface states purpose
     through the ScriptInfo cast);
   - installed and direct artifacts stay equal (locked ports take the
     locked direct lowerer; the FC03 bounded cap has no locked form —
     the threshold is structural and pinned by the s8 cells). *)

open OUnit2

module P = Cabol_pascard.Pascard
module V2 = Cabol_pascard.Canonical_v2
module SR = Cabol_pascard.Script_record
module Ep = Cabol_pascard.Ep_compile
module Pas_lower = Cabol_pascard.Lower
module Pas_ast = Cabol_pascard.Ast
module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3
module Arts = Cabol_backend.Backend_artifacts

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let ( // ) = Filename.concat
let read_text path = In_channel.with_open_bin path In_channel.input_all

(* —— Enrolled route table (frozen against Route_capability.enrolled) —— *)

let rel_fc00 =
  "examples/family/contracts/FC00-always-accept/pascard/port.pascard"

let rel_fc01_claim =
  "examples/family/contracts/FC01-vesting/pascard/claim.pascard"

let rel_fc01_port =
  "examples/family/contracts/FC01-vesting/pascard/port.pascard"

let rel_fc01_refund =
  "examples/family/contracts/FC01-vesting/pascard/refund.pascard"

let rel_fc02 =
  "examples/family/contracts/FC02-hello-owner/pascard/port.pascard"

let rel_fc03 =
  "examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard"

let rel_fc04 =
  "examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard"

let rel_fc05 =
  "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard"

let rel_fc06 =
  "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard"

let rel_fc07 =
  "examples/family/contracts/FC07-gift-simple/pascard/port.pascard"

let abs rel = project_root // rel

let purpose_of_string name =
  match Cabol_kernel.Script_context.purpose_of_string name with
  | Some purpose -> purpose
  | None -> failwith ("unknown purpose " ^ name)

let enrolled_table : (string * string * Cabol_kernel.Script_context.purpose)
                     list =
  [ ("FC00", rel_fc00, purpose_of_string "spending");
    ("FC01-claim", rel_fc01_claim, purpose_of_string "spending");
    ("FC01-port", rel_fc01_port, purpose_of_string "spending");
    ("FC01-refund", rel_fc01_refund, purpose_of_string "spending");
    ("FC02", rel_fc02, purpose_of_string "spending");
    ("FC03", rel_fc03, purpose_of_string "spending");
    ("FC04", rel_fc04, purpose_of_string "minting");
    ("FC05", rel_fc05, purpose_of_string "spending");
    ("FC06", rel_fc06, purpose_of_string "spending");
    ("FC07", rel_fc07, purpose_of_string "spending") ]

(* Freeze the private capability ledger: the exact ten routes, sources, and
   required purposes. The 10x5 wrong-purpose execution matrix over these
   routes stays in test_ox_e01_e03_e09_route_consolidation.ml. *)
let test_route_ledger_frozen _ =
  List.iter
    (fun (id, rel, _) ->
      assert_bool (id ^ " source exists") (Sys.file_exists (abs rel)))
    enrolled_table;
  assert_equal ~msg:"ten enrolled PasCard routes" ~printer:string_of_int 10
    (List.length enrolled_table);
  let ledger = P.Route_capability.enrolled in
  assert_equal ~msg:"ledger size" ~printer:string_of_int 10 (List.length ledger);
  List.iter2
    (fun (id, rel, required) entry ->
      assert_equal ~msg:(id ^ " ledger id") id entry.P.Route_capability.id;
      assert_equal ~msg:(id ^ " ledger rel_source") rel
        entry.P.Route_capability.rel_source;
      assert_equal ~msg:(id ^ " ledger required_purpose") required
        entry.P.Route_capability.required_purpose)
    enrolled_table ledger

(* —— Compile through the shipped public route; one artifact per route —— *)

(* Direct lowerers use the same source and output path as the installed CLI.
   Their program is evaluated only after all serialized artifact bytes match. *)
let assert_artifact_identity ~label (shipped : Arts.t) (direct : Arts.t) =
  (* The public CLI's existing text publication contract appends one newline
     when the payload lacks one. Compare that exact serialization; do not
     trim, parse, normalize names, or otherwise rewrite artifact bytes. *)
  let published text =
    if String.ends_with ~suffix:"\n" text then text else text ^ "\n"
  in
  assert_equal ~msg:(label ^ ": pretty UPLC identity")
    ~printer:(fun s -> Printf.sprintf "length=%d suffix=%S" (String.length s)
      (String.sub s (max 0 (String.length s - 12)) (min 12 (String.length s))))
    shipped.Arts.uplc_text (published direct.Arts.uplc_text);
  assert_equal ~msg:(label ^ ": compact UPLC identity")
    shipped.Arts.uplc_compact_text (Option.map published direct.Arts.uplc_compact_text);
  assert_equal ~msg:(label ^ ": fingerprint identity")
    shipped.Arts.build_fingerprint (published direct.Arts.build_fingerprint);
  assert_equal ~msg:(label ^ ": source map identity")
    shipped.Arts.source_map_v3 (Option.map published direct.Arts.source_map_v3)

let canonical_direct ~label ~output_file path =
  let source = read_text path in
  match V2.parse ~filename:path source with
  | Error _ ->
      assert_failure (label ^ ": canonical direct parse failed")
  | Ok parsed -> (
      let outcome =
        V2.compile_typed ~filename:path ~output_file ~source parsed.V2.typed
      in
      match outcome.Compile.artifacts with
      | Some artifacts -> artifacts
      | None ->
          assert_failure
            (label ^ ": direct canonical lowerer produced no artifact: "
            ^ String.concat "; "
                (List.map Diag.to_string outcome.Compile.diagnostics)))

let fc07_direct ~output_file path =
  let source = read_text path in
  let signer : Pas_lower.bound_operand =
    Pas_lower.Op_datum_record
      { field = "beneficiary"; index = 0;
        record_shape =
          { record_name = "GiftDatum"; constr_tag = 0; field_count = 1 };
        subrange = None }
  in
  let outcome =
    SR.compile_with_source_located
      ~purpose:Cabol_kernel.Script_context.Spending
      ~target:Pas_ast.Cardano_uplc_v3
      ~redeemer:Pas_ast.Redeemer_ignored
      ~gated:false ~signer ~validity:Pas_lower.Op_none
      ~filename:path ~output_file ~source
      ~plutus_primary:
        { Diag.filename = path; line_start = 2; line_end = 2;
          col_start = 1; col_end = 10 }
      ()
  in
  match outcome.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      assert_failure
        ("FC07 direct script-record lowerer produced no artifact: "
        ^ String.concat "; "
            (List.map Diag.to_string outcome.Compile.diagnostics))

let locked_direct ~label ~output_file:_ path =
  let source = read_text path in
  let outcome = Ep.compile_source ~filename:path source in
  match outcome.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      assert_failure
        (label ^ ": direct locked lowerer produced no artifact: "
        ^ String.concat "; "
            (List.map Diag.to_string outcome.Compile.diagnostics))

(* Route-aware direct lowerer: locked enrolled ports (lane-88 b1 rewrites)
   take the locked direct lowerer; the older routes keep their walkers.
   FC07 has no old-route form left (its port is locked), so the FC07
   script-record leg only serves pre-locked sources. *)
let direct_lower ~label ~output_file path =
  let source = read_text path in
  if Ep.is_locked_surface source then locked_direct ~label ~output_file path
  else if label = "FC07" then fc07_direct ~output_file path
  else canonical_direct ~label ~output_file path

let compile_installed_route (label, relative, _) =
  let path = abs relative in
  let root = Filename.temp_file "pascard_rb01_" "" in
  Sys.remove root;
  Unix.mkdir root 0o700;
  Fun.protect
    ~finally:(fun () ->
      Array.iter (fun name -> Sys.remove (root // name)) (Sys.readdir root);
      Unix.rmdir root)
    (fun () ->
      let pretty = root // "out.uplc" in
      let compact = root // "compact.uplc" in
      let source_map = root // "out.map" in
      let fingerprint = root // "fingerprint" in
      let blueprint = root // "blueprint.json" in
      let stdout = root // "stdout" and stderr = root // "stderr" in
      let cli = Sys.getenv "PASCARD_INSTALLED_CLI" in
      let command =
        String.concat " "
          (List.map Filename.quote
             [cli; "compile"; "--family-diagnostic"; "--source"; path;
              "--out"; pretty; "--compact-out"; compact; "--map"; source_map;
              "--fingerprint"; fingerprint; "--blueprint"; blueprint])
        ^ " >" ^ Filename.quote stdout ^ " 2>" ^ Filename.quote stderr
      in
      let status = Sys.command command in
      assert_equal ~msg:(label ^ " installed CLI: " ^ read_text stderr)
        ~printer:string_of_int 0 status;
      assert_equal ~msg:(label ^ " installed stdout") "" (read_text stdout);
      assert_equal ~msg:(label ^ " installed stderr") "" (read_text stderr);
      let direct = direct_lower ~label ~output_file:pretty path in
      let shipped =
        { direct with Arts.uplc_text = read_text pretty;
          uplc_compact_text = Some (read_text compact);
          source_map_v3 = Some (read_text source_map);
          build_fingerprint = read_text fingerprint }
      in
      assert_artifact_identity ~label shipped direct;
      shipped)

(* One installed compilation per route for the entire sequential suite.
   Every boundary group gets the same retained immutable program whose bytes
   were checked against the installed CLI, including FC04 I/P and FC05 S/O. *)
let retained_routes =
  List.map (fun ((id, _, _) as route) -> id, lazy (compile_installed_route route))
    enrolled_table

let compile_route ~label path =
  let expected_path =
    List.find_map
      (fun (id, relative, _) -> if id = label then Some (abs relative) else None)
      enrolled_table
    |> Option.get
  in
  assert_equal ~msg:(label ^ " retained source") expected_path path;
  Lazy.force (List.assoc label retained_routes)

let with_retained ~label:_ arts run = run arts

let accept ~(label : string) (arts : Arts.t) (data : U.data) =
  match Eval.evaluate_validator_with_data arts data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject ~(label : string) (arts : Arts.t) (data : U.data) =
  match Eval.evaluate_validator_with_data arts data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

(* —— ScriptContext data builders —— *)

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

let replace_at index value values =
  let rec loop index = function
    | [] -> None
    | _ :: rest when index = 0 -> Some (value :: rest)
    | head :: rest when index > 0 -> (
        match loop (index - 1) rest with
        | None -> None
        | Some rest -> Some (head :: rest))
    | _ -> None
  in
  loop index values

let alter_txinfo_field field value = function
  | U.Constr
      ( context_tag,
        [ U.Constr (txinfo_tag, fields); redeemer; purpose ] ) -> (
      match replace_at field value fields with
      | Some fields ->
          U.Constr
            (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; purpose ])
      | None -> assert_failure "TxInfo field index out of range")
  | _ -> assert_failure "fixture is not a ScriptContext Constr"

let alter_redeemer value = function
  | U.Constr (context_tag, [ txinfo; _; purpose ]) ->
      U.Constr (context_tag, [ txinfo; value; purpose ])
  | _ -> assert_failure "fixture is not a ScriptContext Constr"

let with_signatories signers =
  alter_txinfo_field Pv3.TxInfo.signatories
    (U.DataList (List.map (fun s -> U.B (Bytes.of_string s)) signers))

let with_outputs outputs =
  alter_txinfo_field Pv3.TxInfo.outputs
    (U.DataList
       (List.map
          (fun (pkh, lovelace) ->
            Fx.data_teaching_txout ~address:pkh ~lovelace ())
          outputs))

(* Base Spending context from the kernel fixture (16-field TxInfo, one
   beneficiary output, validity lower 1000). *)
let spending_base () =
  Fx.to_script_context_data ~signatories:[ "ben" ] ~validity_lower:1000
    ~output_addrs:[ ("ben", 40) ]
    (Fx.Spending
       { tx_id = "rb01"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 1000; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "ben" })

(* Spending context with an explicit Just datum, redeemer, signatories,
   outputs, and validity lower, sharing the fixture's TxInfo base. *)
let spending_with_datum ~datum ~redeemer ~signatories ~outputs ~validity_lower () =
  let script_info =
    data_constr Pv3.ScriptInfo.spending_tag
      [ data_constr 0
          [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
        just_datum datum ]
  in
  let data =
    spending_base ()
    |> with_signatories signatories
    |> with_outputs outputs
    |> alter_txinfo_field Pv3.TxInfo.valid_range
         (Fx.data_teaching_valid_range ~lower:validity_lower ())
    |> alter_redeemer redeemer
  in
  match data with
  | U.Constr (context_tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (context_tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending_with_datum: not a ScriptContext Constr"

let hex_bytes hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex literal " ^ hex)

(* Fillers are 28-byte hashes: the locked signatory walk (FAM-2/LD-P3,
   pinned in test_fc07_datum_arity) requires every list element to decode
   as a 28-byte key hash, like the datum key slots. The retired routes
   tolerated short labels; the locked ports reject them as malformed, so
   boundary fillers carry ledger-shaped bytes on both routes. *)
let filler_signers count prefix =
  List.init count (fun index ->
      let s = Printf.sprintf "%s-%d" prefix index in
      let pad = 28 - String.length s in
      if pad < 0 then
        assert_failure ("filler label exceeds 28 bytes: " ^ s)
      else if pad = 0 then s
      else s ^ String.make pad '.')

(* Ledger-shaped stand-in for the teaching "ben" beneficiary: 28 bytes so
   locked datum casts and the signatory walk accept it. *)
let ben28 = String.make 28 'b'

(* Ledger-shaped FC05 vault keys (r2 item 4): the enrolled vault is locked
   surface, so its PaymentKeyHash datum fields and signatories must be
   28 bytes; the short "ben"/"cust"/"other" labels the older route
   tolerated reject as malformed. The frozen Constr 0
   [beneficiary, custodian, deadline, minimum] ABI is unchanged. *)
let cust28 = String.make 28 'c'
let other28 = String.make 28 'o'

(* Ledger-shaped FC06 keys: the locked FC06 port reads seller/buyer as
   PaymentKeyHash datum fields and signatories through the 28-byte
   signatory walk (FAM-2/LD-P3), so the short teaching labels the older
   route tolerated reject as malformed. Outputs stay short: unwalked. *)
let seller28 = String.make 28 's'
let buyer28 = String.make 28 'b'

let distinct_outputs count prefix =
  List.init count (fun index -> (prefix, index + 1))

(* —— Signatory list: no profile cap —— *)

(* Required signer last among 9 accepts, first with eight fillers accepts,
   and a list of fillers without that signer rejects. *)
let literal_signer_boundary ~route ~label ~required ~arts () =
  with_retained ~label:route arts (fun arts ->
      let data signers = with_signatories signers (spending_base ()) in
      accept
        ~label:(route ^ "/" ^ label ^ ": required signer last at 8")
        arts
        (data (filler_signers 7 (label ^ "-filler") @ [ required ]));
      accept
        ~label:(route ^ "/" ^ label ^ ": required signer last at 9")
        arts
        (data (filler_signers 8 (label ^ "-filler") @ [ required ]));
      accept
        ~label:(route ^ "/" ^ label ^ ": required signer first + ninth accepts")
        arts
        (data (required :: filler_signers 8 (label ^ "-filler")));
      reject
        ~label:(route ^ "/" ^ label ^ ": required signer absent rejects")
        arts
        (data (filler_signers 9 (label ^ "-filler"))))

let fc02_owner =
  hex_bytes "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"

let fc01_cust =
  hex_bytes "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

let test_s8_signer_boundaries _ =
  (* FC01-claim / FC01-port: datum-bound beneficiary signer walk. *)
  List.iter
    (fun (route, rel) ->
      let arts = compile_route ~label:route (abs rel) in
      with_retained ~label:route arts (fun arts ->
          let data signers =
            spending_with_datum
              ~datum:
                (Fx.data_vesting_datum ~beneficiary:ben28 ~deadline_ms:1000)
              ~redeemer:(data_i 0) ~signatories:signers
              ~outputs:[ (ben28, 40) ] ~validity_lower:1000 ()
          in
          accept ~label:(route ^ ": beneficiary last at 8") arts
            (data (filler_signers 7 (route ^ "-f") @ [ ben28 ]));
          accept ~label:(route ^ ": beneficiary last at 9") arts
            (data (filler_signers 8 (route ^ "-f") @ [ ben28 ]));
          accept
            ~label:(route ^ ": beneficiary first + ninth accepts")
            arts
            (data (ben28 :: filler_signers 8 (route ^ "-f")));
          reject
            ~label:(route ^ ": beneficiary absent rejects")
            arts
            (data (filler_signers 9 (route ^ "-f")))))
    [ ("FC01-claim", rel_fc01_claim); ("FC01-port", rel_fc01_port) ];
  (* FC01-refund: literal custodian signer walk. *)
  literal_signer_boundary ~route:"FC01-refund" ~label:"cust"
    ~required:fc01_cust
    ~arts:(compile_route ~label:"FC01-refund" (abs rel_fc01_refund))
    ();
  (* FC02: owner const signer walk (redeemer message satisfied). *)
  let fc02 = compile_route ~label:"FC02" (abs rel_fc02) in
  with_retained ~label:"FC02" fc02 (fun arts ->
      let data signers =
        alter_redeemer (U.B (Bytes.of_string "Hello, World!"))
          (with_signatories signers (spending_base ()))
      in
      accept ~label:"FC02: owner last at 8" arts
        (data (filler_signers 7 "fc02-f" @ [ fc02_owner ]));
      accept ~label:"FC02: owner last at 9" arts
        (data (filler_signers 8 "fc02-f" @ [ fc02_owner ]));
      accept ~label:"FC02: owner first + ninth accepts" arts
        (data (fc02_owner :: filler_signers 8 "fc02-f"));
      reject ~label:"FC02: owner absent rejects" arts
        (data (filler_signers 9 "fc02-f")))

(* —— O=8 output boundary matrix (FC05 family Claim payment walk) —— *)

let fc05_vault_datum () =
  data_constr 0
    [ U.B (Bytes.of_string ben28); U.B (Bytes.of_string cust28);
      data_i 1000; data_i 40 ]

let fc05_claim_data ~signatories ~outputs =
  spending_with_datum ~datum:(fc05_vault_datum ()) ~redeemer:(data_constr 0 [])
    ~signatories ~outputs ~validity_lower:1000 ()

let test_o8_output_boundaries _ =
  let arts = compile_route ~label:"FC05" (abs rel_fc05) in
  with_retained ~label:"FC05-O" arts (fun arts ->
      let unrelated = distinct_outputs 7 "fc05-o" in
      accept ~label:"FC05 claim: required payment last at 8" arts
        (fc05_claim_data ~signatories:[ ben28 ]
           ~outputs:(unrelated @ [ (ben28, 40) ]));
      accept ~label:"FC05 claim: required payment last at 9" arts
        (fc05_claim_data ~signatories:[ ben28 ]
           ~outputs:(distinct_outputs 8 "fc05-o" @ [ (ben28, 40) ]));
      accept
        ~label:"FC05 claim: sufficient payment first + ninth output accepts"
        arts
        (fc05_claim_data ~signatories:[ ben28 ]
           ~outputs:((ben28, 40) :: distinct_outputs 8 "fc05-o"));
      reject
        ~label:"FC05 claim: nine outputs without the payment rejects"
        arts
        (fc05_claim_data ~signatories:[ ben28 ]
           ~outputs:(distinct_outputs 9 "fc05-o"));
      accept ~label:"FC05 claim: eight outputs with payment first" arts
        (fc05_claim_data ~signatories:[ ben28 ]
           ~outputs:((ben28, 40) :: distinct_outputs 7 "fc05-o"));
      (* Cancel does not inspect outputs: nine outputs still accept. *)
      accept
        ~label:"FC05 cancel: nine outputs accept (no output walk)"
        arts
        (spending_with_datum ~datum:(fc05_vault_datum ())
           ~redeemer:(data_constr 1 []) ~signatories:[ cust28 ]
           ~outputs:(distinct_outputs 9 "fc05-cancel-o") ~validity_lower:0 ()))

(* —— I=64 authority-input boundary matrix (FC04) —— *)

let authority_txid = hex_bytes (String.make 64 '1')

let current_policy =
  hex_bytes "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let filler_refs count prefix =
  List.init count (fun index -> (Printf.sprintf "%s-%d" prefix index, 0))

let minting_base ~policy ?(entries = [ (current_policy, [ ("nft", 1) ]) ])
    ?(input_refs = [ (authority_txid, 0) ]) () =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries)
    ~input_refs
    (Fx.Minting
       { currency_symbol = policy; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

let test_i64_input_boundaries _ =
  let arts = compile_route ~label:"FC04" (abs rel_fc04) in
  with_retained ~label:"FC04-I" arts (fun arts ->
      accept ~label:"FC04: authority last at 64 inputs" arts
        (minting_base ~policy:current_policy
           ~input_refs:(filler_refs 63 "fc04-itx" @ [ (authority_txid, 0) ])
           ());
      accept ~label:"FC04: authority last at 65 inputs" arts
        (minting_base ~policy:current_policy
           ~input_refs:(filler_refs 64 "fc04-itx" @ [ (authority_txid, 0) ])
           ());
      accept ~label:"FC04: authority first + long tail accepts" arts
        (minting_base ~policy:current_policy
           ~input_refs:((authority_txid, 0) :: filler_refs 64 "fc04-itx")
           ());
      reject ~label:"FC04: authority missing control" arts
        (minting_base ~policy:current_policy
           ~input_refs:(filler_refs 64 "fc04-itx")
           ()))

(* —— P=64 outer mint-policy boundary matrix (FC04) —— *)

let filler_policies count =
  List.init count (fun index -> (Printf.sprintf "fc04-p%d" index, [ ("nft", 1) ]))

let test_p64_policy_boundaries _ =
  let arts = compile_route ~label:"FC04" (abs rel_fc04) in
  with_retained ~label:"FC04-P" arts (fun arts ->
      accept ~label:"FC04: current policy last at 64" arts
        (minting_base ~policy:current_policy
           ~entries:(filler_policies 63 @ [ (current_policy, [ ("nft", 1) ]) ])
           ());
      accept ~label:"FC04: current policy last at 65" arts
        (minting_base ~policy:current_policy
           ~entries:(filler_policies 64 @ [ (current_policy, [ ("nft", 1) ]) ])
           ());
      accept ~label:"FC04: current policy first + long tail accepts" arts
        (minting_base ~policy:current_policy
           ~entries:((current_policy, [ ("nft", 1) ]) :: filler_policies 64)
           ());
      (* Inner exact-singleton rule for the current policy is unchanged. *)
      reject ~label:"FC04: current policy with two tokens" arts
        (minting_base ~policy:current_policy
           ~entries:
             ((current_policy, [ ("nft", 1); ("other", 1) ])
             :: filler_policies 3)
           ());
      reject ~label:"FC04: current policy with quantity two" arts
        (minting_base ~policy:current_policy
           ~entries:((current_policy, [ ("nft", 2) ]) :: filler_policies 3)
           ()))

(* —— FC03 authorized-threshold + FC06 hashlock S=8 matrix —— *)

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2_hex = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"

let test_fc03_s8_threshold_boundaries _ =
  let arts = compile_route ~label:"FC03" (abs rel_fc03) in
  with_retained ~label:"FC03-S" arts (fun arts ->
      let a1 = hex_bytes a1_hex and a2 = hex_bytes a2_hex in
      let data signers = with_signatories signers (spending_base ()) in
      (* Required authorized signers as the LAST two of exactly 8 accept. *)
      accept ~label:"FC03: required signers last two of 8" arts
        (data (filler_signers 6 "fc03-f" @ [ a1; a2 ]));
      (* No author cap on the port: nine signers accept when both keys are
         present, including at the end. One authorized key still rejects. *)
      accept ~label:"FC03: required signers last two of 9" arts
        (data (filler_signers 7 "fc03-f" @ [ a1; a2 ]));
      accept ~label:"FC03: required signers first + seventh filler" arts
        (data (a1 :: a2 :: filler_signers 7 "fc03-f"));
      reject ~label:"FC03: one authorized signer rejects" arts
        (data [ a1 ]))

let fc06_hashlock =
  hex_bytes "095025ec13296556e1d2e7d32f9711fd03062eca03fcd192f4ea485c55f77365"

let fc06_htlc_datum () =
  data_constr 0
    [ U.B (Bytes.of_string seller28); U.B (Bytes.of_string buyer28);
      U.B (Bytes.of_string fc06_hashlock); data_i 1000 ]

let test_fc06_s8_signer_boundaries _ =
  let arts = compile_route ~label:"FC06" (abs rel_fc06) in
  with_retained ~label:"FC06-S" arts (fun arts ->
      let claim signers =
        spending_with_datum ~datum:(fc06_htlc_datum ())
          ~redeemer:(data_constr 0 [ U.B (Bytes.of_string "rb01-preimage") ])
          ~signatories:signers ~outputs:[ ("buyer", 1) ] ~validity_lower:1000 ()
      in
      accept ~label:"FC06 claim: buyer last at 8" arts
        (claim (filler_signers 7 "fc06-f" @ [ buyer28 ]));
      accept ~label:"FC06 claim: buyer last at 9" arts
        (claim (filler_signers 8 "fc06-f" @ [ buyer28 ]));
      accept ~label:"FC06 claim: buyer first + ninth accepts" arts
        (claim (buyer28 :: filler_signers 8 "fc06-f"));
      reject ~label:"FC06 claim: buyer absent rejects" arts
        (claim (filler_signers 9 "fc06-f"));
      let refund signers =
        spending_with_datum ~datum:(fc06_htlc_datum ())
          ~redeemer:(data_constr 1 []) ~signatories:signers
          ~outputs:[ ("seller", 1) ] ~validity_lower:1001 ()
      in
      accept ~label:"FC06 refund: seller last at 8" arts
        (refund (filler_signers 7 "fc06-rf" @ [ seller28 ]));
      accept ~label:"FC06 refund: seller last at 9" arts
        (refund (filler_signers 8 "fc06-rf" @ [ seller28 ]));
      accept ~label:"FC06 refund: seller first + ninth accepts" arts
        (refund (seller28 :: filler_signers 8 "fc06-rf"));
      reject ~label:"FC06 refund: seller absent rejects" arts
        (refund (filler_signers 9 "fc06-rf")))

(* —— FC05 Claim/Cancel signer walks and FC07 record signer walk —— *)

let test_fc05_fc07_s8_signer_boundaries _ =
  let fc05 = compile_route ~label:"FC05" (abs rel_fc05) in
  with_retained ~label:"FC05-S" fc05 (fun arts ->
      accept ~label:"FC05 claim: beneficiary last at 8" arts
        (fc05_claim_data
           ~signatories:(filler_signers 7 "fc05-f" @ [ ben28 ])
           ~outputs:[ (ben28, 40) ]);
      accept ~label:"FC05 claim: beneficiary last at 9" arts
        (fc05_claim_data
           ~signatories:(filler_signers 8 "fc05-f" @ [ ben28 ])
           ~outputs:[ (ben28, 40) ]);
      accept ~label:"FC05 claim: beneficiary first + ninth accepts" arts
        (fc05_claim_data
           ~signatories:(ben28 :: filler_signers 8 "fc05-f")
           ~outputs:[ (ben28, 40) ]);
      reject ~label:"FC05 claim: beneficiary absent rejects" arts
        (fc05_claim_data
           ~signatories:(filler_signers 9 "fc05-f")
           ~outputs:[ (ben28, 40) ]);
      accept ~label:"FC05 cancel: custodian last at 8" arts
        (spending_with_datum ~datum:(fc05_vault_datum ())
           ~redeemer:(data_constr 1 [])
           ~signatories:(filler_signers 7 "fc05-cf" @ [ cust28 ])
           ~outputs:[ (other28, 0) ] ~validity_lower:0 ());
      accept ~label:"FC05 cancel: custodian last at 9" arts
        (spending_with_datum ~datum:(fc05_vault_datum ())
           ~redeemer:(data_constr 1 [])
           ~signatories:(filler_signers 8 "fc05-cf" @ [ cust28 ])
           ~outputs:[ (other28, 0) ] ~validity_lower:0 ());
      accept ~label:"FC05 cancel: custodian with ninth signer accepts" arts
        (spending_with_datum ~datum:(fc05_vault_datum ())
           ~redeemer:(data_constr 1 [])
           ~signatories:(cust28 :: filler_signers 8 "fc05-cf")
           ~outputs:[ (other28, 0) ] ~validity_lower:0 ());
      reject ~label:"FC05 cancel: custodian absent rejects" arts
        (spending_with_datum ~datum:(fc05_vault_datum ())
           ~redeemer:(data_constr 1 [])
           ~signatories:(filler_signers 9 "fc05-cf")
           ~outputs:[ (other28, 0) ] ~validity_lower:0 ()));
  let fc07 = compile_route ~label:"FC07" (abs rel_fc07) in
  with_retained ~label:"FC07-S" fc07 (fun arts ->
      let data signers =
        spending_with_datum
          ~datum:(data_constr 0 [ U.B (Bytes.of_string ben28) ])
          ~redeemer:(data_i 0) ~signatories:signers
          ~outputs:[ ("ben", 1) ] ~validity_lower:0 ()
      in
      (* The FC07 datum-arity suite keeps first-at-8 and both S=9 orders;
         this is the missing last-at-8 order on the shipped route. *)
      accept ~label:"FC07: beneficiary last at 8" arts
        (data (filler_signers 7 "fc07-f" @ [ ben28 ])))

(* —— FC00: no dummy on-chain walk; Spending gate stays —— *)

let test_fc00_has_no_dummy_walk _ =
  let arts = compile_route ~label:"FC00" (abs rel_fc00) in
  with_retained ~label:"FC00" arts (fun arts ->
      (* FC00 inspects neither outputs nor signatories: over-bound lists
         must still accept, proving no dummy bounded walk was added. *)
      accept ~label:"FC00: nine outputs accept (no output walk)" arts
        (with_outputs (distinct_outputs 9 "fc00-o") (spending_base ()));
      accept ~label:"FC00: nine signatories accept (no signer walk)" arts
        (with_signatories (filler_signers 9 "fc00-s") (spending_base ())))

(* —— FC03 `bounded N` is an author cap; N < 1 is PASC-P5-E010 —— *)

let has_substring hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  n <> 0 && go 0

let replace_first source needle replacement =
  let rec find index =
    if index + String.length needle > String.length source then None
    else if String.sub source index (String.length needle) = needle then
      Some index
    else find (index + 1)
  in
  match find 0 with
  | None -> assert_failure ("mutation anchor missing: " ^ needle)
  | Some index ->
      String.sub source 0 index ^ replacement
      ^ String.sub source (index + String.length needle)
          (String.length source - index - String.length needle)

let test_fc03_bounded_assertion_agrees_with_sealed_profile _ =
  let source = read_text (abs rel_fc03) in
  if Ep.is_locked_surface source then (
    (* Locked FC03 expresses the 2-of-3 threshold structurally (a Boolean
       combination of SignedBy legs); there is no bounded-cap form, so the
       author-cap mutation has no anchor. The threshold behavior itself is
       pinned by the s8 cells above; here the enrolled port must compile. *)
    let outcome = P.compile_source source in
    assert_bool "locked FC03 compiles"
      (outcome.Compile.artifacts <> None
      && not
           (List.exists
              (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
              outcome.Compile.diagnostics)))
  else (
    let with_bound n =
    replace_first source "Signatories in"
      ("Signatories bounded " ^ string_of_int n ^ " in")
  in
  let refuse label source =
    let outcome = P.compile_source source in
    assert_equal ~msg:(label ^ ": no artifacts") None outcome.Compile.artifacts;
    let errors =
      List.filter
        (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
        outcome.Compile.diagnostics
    in
    assert_bool (label ^ ": one owned error") (errors <> []);
    let diagnostic = List.hd errors in
    assert_equal ~msg:label "PASC-P5-E010" diagnostic.Diag.code;
    match diagnostic.Diag.primary with
    | None -> assert_failure (label ^ ": primary span")
    | Some loc ->
        assert_bool (label ^ ": primary line") (loc.Diag.line_start >= 1)
  in
  (* N >= 1 is an author cap and compiles. N < 1 is PASC-P5-E010. *)
  let nine = P.compile_source (with_bound 9) in
  assert_bool "bounded 9 compiles"
    (nine.Compile.artifacts <> None
    && not
         (List.exists
            (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
            nine.Compile.diagnostics));
  refuse "bounded 0" (with_bound 0);
  refuse "bounded -1" (with_bound (-1)))

(* —— Source-purpose mutations: owned refusal, no artifact —— *)

let purpose_mutation (id, rel, _) =
  let source = read_text (abs rel) in
  let assert_refused label mutated =
    let outcome = P.compile_source mutated in
    assert_equal ~msg:(label ^ ": no artifacts") None
      outcome.Compile.artifacts;
    let errors =
      List.filter
        (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
        outcome.Compile.diagnostics
    in
    assert_bool (label ^ ": at least one error") (errors <> []);
    List.iter
      (fun (d : Diag.t) ->
        assert_bool (label ^ ": owned PASC diagnostic code")
          (String.length d.Diag.code >= 5
          && String.sub d.Diag.code 0 5 = "PASC-"))
      errors;
    match (List.hd errors).Diag.primary with
    | None -> assert_failure (label ^ ": primary span")
    | Some loc ->
        assert_bool (label ^ ": primary line") (loc.Diag.line_start >= 1)
  in
  if Ep.is_locked_surface source then (
    (* Locked states its purpose through the ScriptInfo cast; a purpose
       line is refused at parse (E002) and an unknown script type is
       refused at unit resolution (E005). Minting ports cast to
       MintingScript instead of SpendingScript. *)
    assert_refused (id ^ "/purpose-line") (source ^ "\npurpose withdrawing\n");
    let anchor =
      if has_substring source "PlutusV3.SpendingScript" then
        "PlutusV3.SpendingScript"
      else "PlutusV3.MintingScript"
    in
    assert_refused (id ^ "/unknown-script")
      (replace_first source anchor "PlutusV3.NoSuchScript"))
  else
    let mutated =
      match id with
    | "FC00" ->
        (* Empty accept is GEN-7 purpose-generic. Keep a parse-level
           refusal with an unknown purpose token. *)
        replace_first source "params Context\n"
          "params Context\npurpose not-a-purpose\n"
    | "FC01-claim" ->
        replace_first source "params Context\n"
          "params Context\npurpose minting\n"
    | "FC01-port" ->
        replace_first source "params Context;\n"
          "params Context\npurpose minting\n"
    | "FC01-refund" ->
        (* Signer-only teaching legs compose under a remaining purpose.
           Keep a parse-level refusal with an unknown purpose token. *)
        replace_first source "params Context\n"
          "params Context\npurpose not-a-purpose\n"
    | "FC02" ->
        replace_first source "params Context\n"
          "params Context\npurpose not-a-purpose\n"
    | "FC03" ->
        replace_first source "params Context\n"
          "params Context\npurpose minting\n"
    | "FC04" ->
        replace_first source "purpose minting\n" "purpose rewarding\n"
    | "FC05" ->
        replace_first source "params Context\n"
          "params Context\npurpose minting\n"
    | "FC06" ->
        replace_first source "params Context\n"
          "params Context\npurpose minting\n"
    | "FC07" ->
        replace_first source "purpose spending\n" "purpose minting\n"
    | _ -> assert_failure "unknown route"
  in
  assert_refused (id ^ " purpose mutation") mutated

let test_source_purpose_mutations _ = List.iter purpose_mutation enrolled_table

(* —— Installed/shipped route artifact == direct lowerer artifact —— *)


let test_installed_direct_identity _ =
  List.iter (fun (_, retained) -> ignore (Lazy.force retained)) retained_routes

let suite =
  "rb01-enrolled-route-bounds"
  >::: [ "route ledger frozen" >:: test_route_ledger_frozen;
         "s8 signer boundaries" >:: test_s8_signer_boundaries;
         "o8 output boundaries" >:: test_o8_output_boundaries;
         "i64 input boundaries" >:: test_i64_input_boundaries;
         "p64 policy boundaries" >:: test_p64_policy_boundaries;
         "fc03 s8 threshold boundaries" >:: test_fc03_s8_threshold_boundaries;
         "fc06 s8 signer boundaries" >:: test_fc06_s8_signer_boundaries;
         "fc05 fc07 s8 signer boundaries"
         >:: test_fc05_fc07_s8_signer_boundaries;
         "fc00 has no dummy walk" >:: test_fc00_has_no_dummy_walk;
         "fc03 bounded assertion agrees with sealed profile"
         >:: test_fc03_bounded_assertion_agrees_with_sealed_profile;
         "source purpose mutations" >:: test_source_purpose_mutations;
         "installed direct identity" >:: test_installed_direct_identity ]

let () = run_test_tt_main suite
