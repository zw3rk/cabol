(** Hydra DOOM v0.9.0 M3 polyglot suite: canonical schema/CBOR goldens,
    atomic withdraw-0 evaluation of the five Plutus V3 validators in
    checked and unchecked modes (Eval_reference + real pluc parity,
    FLAT size and ExBudget bounds), live uplcrane execution of the
    Karda and AdaBasic off-chain programs, and Blaster Lean 4 project
    generation for the on-chain validators.

    Sources live in [examples/hydra_doom/] and are read from the
    workspace root (the dune stanza chdirs there). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module D = Cabol_backend.Diagnostic
module O = Cabol_common.Optimization_level
module CP = Cabol_common.Check_policy
module Eval = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process
module FF = Cabol_backend.Foreign_ffi
module BF = Cabol_blaster.Blaster_family

let read_file path = In_channel.with_open_bin path In_channel.input_all

let example name = Filename.concat "examples/hydra_doom" name

let diag_text ds = String.concat "\n" (List.map D.to_string ds)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n > h && false || (i + n <= h && (String.sub hay i n = needle || go (i + 1)))
  in
  n = 0 || go 0

(* ------------------------------------------------------------------ *)
(* Check policies: default (checked) and --unchecked tracks.           *)
(* ------------------------------------------------------------------ *)

let policy_of_args args =
  match CP.extract ~value_options:[] args with
  | Ok (cli, _) -> CP.merge ~cli ~source:[]
  | Error (_, msg) -> failwith msg

let checked_policy = policy_of_args [ "--checked=all" ]

let unchecked_policy =
  policy_of_args
    [ "--unchecked=ledger-context,fault-guards,purpose,payload-shape,\
       purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds" ]

let unchecked_cli =
  match CP.extract ~value_options:[]
      [ "--unchecked=ledger-context,fault-guards,purpose,payload-shape,\
         purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds" ] with
  | Ok (cli, _) -> cli
  | Error (_, msg) -> failwith msg

let checked_cli =
  match CP.extract ~value_options:[] [ "--checked=all" ] with
  | Ok (cli, _) -> cli
  | Error (_, msg) -> failwith msg

(* ------------------------------------------------------------------ *)
(* Canonical Hydra DOOM Plutus Data.                                   *)
(* ------------------------------------------------------------------ *)

let uB b = U.B b
let uI n = U.I (Z.of_int n)
let uC tag fs = (U.Constr (Z.of_int tag, fs) : U.data)
let uL xs = U.DataList xs
let uM kvs = U.Map kvs
let just d = uC 0 [ d ]
let nothing = uC 1 []

let player1 = Bytes.make 28 'A'
let player2 = Bytes.make 28 'B'
let script_h = Bytes.make 28 'H'
let txid_b = Bytes.make 32 'T'
let wad_hash = Bytes.make 32 'W'
let match_id = Bytes.make 32 'M'
let mem_hash = Bytes.make 32 'H'

let pot = 1_000_000
let winner_payout = 900_000
let fee_payout = 100_000
let last_gametic = 1200

let state_of_tag tag = uC tag []

let match_datum ~state_tag =
  uC 0
    [
      uB match_id;
      uB wad_hash;
      uB player1;
      uB player2;
      uI pot;
      state_of_tag state_tag;
      uI last_gametic;
      uB mem_hash;
    ]

let datum_active = match_datum ~state_tag:2
let datum_lobby = match_datum ~state_tag:0

let ticcmd ~slot ~fwd ~side ~turn ~buttons =
  uC 0 [ uI slot; uI fwd; uI side; uI turn; uI buttons ]

let ticcmd_ok = ticcmd ~slot:0 ~fwd:10 ~side:(-3) ~turn:100 ~buttons:0
let ticcmd_ok2 = ticcmd ~slot:1 ~fwd:20 ~side:5 ~turn:(-40) ~buttons:1
let ticcmd_bad = ticcmd ~slot:0 ~fwd:127 ~side:0 ~turn:0 ~buttons:0

let ticbatch ~start ~count ~cmds ~hash =
  uC 0 [ uI start; uI count; uL cmds; uB hash ]

let ticbatch_ok = ticbatch ~start:1200 ~count:2 ~cmds:[ ticcmd_ok; ticcmd_ok2 ] ~hash:mem_hash
let ticbatch_badcmd = ticbatch ~start:1200 ~count:1 ~cmds:[ ticcmd_bad ] ~hash:mem_hash

let ticbatch_badhash =
  ticbatch ~start:1200 ~count:1 ~cmds:[ ticcmd_ok ]
    ~hash:(Bytes.make 31 'H')

let ticbatch_zerocount =
  ticbatch ~start:1200 ~count:0 ~cmds:[ ticcmd_ok ] ~hash:mem_hash

let settle_redeemer = uC 2 [ uB player1; uI winner_payout; uI fee_payout ]
let settle_short = uC 2 [ uB player1; uI 400_000; uI fee_payout ]
let start_ok = uC 0 [ uB wad_hash ]
let start_badwad = uC 0 [ uB (Bytes.make 32 'X') ]

(* ------------------------------------------------------------------ *)
(* TxInfo / ScriptContext fixtures (golden V3 shapes).                 *)
(* ------------------------------------------------------------------ *)

let addr_pkh pkh = uC 0 [ uC 0 [ uB pkh ]; uC 1 [] ]
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]

let value_of lovelace =
  uM [ (uB Bytes.empty, uM [ (uB Bytes.empty, uI lovelace) ]) ]

let txout addr lovelace datum =
  let datum_f = match datum with None -> uC 0 [] | Some d -> uC 2 [ d ] in
  uC 0 [ addr; value_of lovelace; datum_f; uC 1 [] ]

let txin idx out = uC 0 [ uC 0 [ uB txid_b; uI idx ]; out ]

let bound ext closed = uC 0 [ ext; uC (if closed then 1 else 0) [] ]
let neginf = uC 0 []
let posinf = uC 2 []
let all_time = uC 0 [ bound neginf true; bound posinf true ]

let script_cred = uC 1 [ uB script_h ]
let spent_ref = uC 0 [ uB txid_b; uI 0 ]

let escrow_input =
  txin 0 (txout (addr_script script_h) pot (Some datum_active))

let outputs_happy =
  [ txout (addr_pkh player1) winner_payout None; txout (addr_pkh player2) fee_payout None ]

let outputs_short =
  [ txout (addr_pkh player1) 400_000 None; txout (addr_pkh player2) fee_payout None ]

let txinfo_of outputs =
  uC 0
    [
      uL [ escrow_input ];
      uL [];
      uL outputs;
      uI 1;
      uM [];
      uL [];
      uM [ (script_cred, uI 0) ];
      all_time;
      uL [ uB player1; uB player2 ];
      uM [];
      uM [];
      uB txid_b;
      uM [];
      uL [];
      nothing;
      nothing;
    ]

let ctx_of ~outputs ~redeemer ~scriptinfo =
  uC 0 [ txinfo_of outputs; redeemer; scriptinfo ]

let spending_ctx ~outputs ~redeemer ~datum =
  ctx_of ~outputs ~redeemer ~scriptinfo:(uC 1 [ spent_ref; just datum ])

let rewarding_ctx ~outputs ~redeemer =
  ctx_of ~outputs ~redeemer ~scriptinfo:(uC 2 [ script_cred ])

(* ------------------------------------------------------------------ *)
(* Schema JSON and CBOR goldens.                                       *)
(* ------------------------------------------------------------------ *)

let json_member name json = Yojson.Safe.Util.member name json
let json_int json = Yojson.Safe.Util.to_int json
let json_string json = Yojson.Safe.Util.to_string json

let field_names fields =
  List.map (fun f -> json_string (json_member "name" f)) fields

let field_types fields =
  List.map (fun f -> json_string (json_member "type" f)) fields

let test_schema _ =
  let json = Yojson.Safe.from_file (example "hydra_doom_schema.json") in
  assert_equal "hydra-doom/v1" (json_string (json_member "schema" json));
  let types = json_member "types" json in
  let md = json_member "MatchDatum" types in
  assert_equal 0 (json_int (json_member "constr" md));
  let mdf = Yojson.Safe.Util.to_list (json_member "fields" md) in
  assert_equal
    [ "match_id"; "wad_hash"; "player1"; "player2"; "pot_lovelace"; "state";
      "last_gametic"; "last_mem_hash" ]
    (field_names mdf);
  assert_equal
    [ "ByteString"; "ByteString"; "ByteString"; "ByteString"; "Integer";
      "MatchState"; "Integer"; "ByteString" ]
    (field_types mdf);
  let ms = Yojson.Safe.Util.to_list (json_member "arms" (json_member "MatchState" types)) in
  assert_equal
    [ (0, "Lobby"); (1, "Ready"); (2, "Active"); (3, "Disputed");
      (4, "Settled"); (5, "Aborted") ]
    (List.map
       (fun a -> (json_int (json_member "constr" a), json_string (json_member "name" a)))
       ms);
  let tc = json_member "TicCmd" types in
  assert_equal 0 (json_int (json_member "constr" tc));
  assert_equal
    [ "player_slot"; "forwardmove"; "sidemove"; "angleturn"; "buttons" ]
    (field_names (Yojson.Safe.Util.to_list (json_member "fields" tc)));
  let tb = json_member "TicBatchRedeemer" types in
  assert_equal 0 (json_int (json_member "constr" tb));
  assert_equal
    [ "start_gametic"; "tic_count"; "cmds"; "new_mem_hash" ]
    (field_names (Yojson.Safe.Util.to_list (json_member "fields" tb)));
  assert_equal "List<TicCmd>"
    (List.nth (field_types (Yojson.Safe.Util.to_list (json_member "fields" tb))) 2);
  let sr = Yojson.Safe.Util.to_list (json_member "arms" (json_member "SettlementRedeemer" types)) in
  assert_equal
    [ (0, "StartMatch"); (1, "SubmitCheckpoint"); (2, "SettleWinner"); (3, "AbortRefund") ]
    (List.map
       (fun a -> (json_int (json_member "constr" a), json_string (json_member "name" a)))
       sr);
  let settle_fields =
    Yojson.Safe.Util.to_list
      (json_member "fields" (List.nth sr 2))
  in
  assert_equal [ "winner_pkh"; "winner_payout"; "fee_payout" ] (field_names settle_fields);
  let abort_fields = Yojson.Safe.Util.to_list (json_member "fields" (List.nth sr 3)) in
  assert_equal [] abort_fields;
  let cv = json_member "canonical_values" json in
  assert_equal pot (json_int (json_member "pot_lovelace" cv));
  assert_equal winner_payout (json_int (json_member "winner_payout" cv));
  assert_equal fee_payout (json_int (json_member "fee_payout" cv));
  assert_equal "Active" (json_string (json_member "state" cv));
  (* Hex canonical values decode to the constructed bytes. *)
  let hex_bytes key =
    let hex = json_string (json_member key cv) in
    Bytes.init (String.length hex / 2) (fun i ->
        Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  in
  assert_equal player1 (hex_bytes "player1_hex");
  assert_equal player2 (hex_bytes "player2_hex");
  assert_equal wad_hash (hex_bytes "wad_hash_hex");
  assert_equal match_id (hex_bytes "match_id_hex");
  assert_equal mem_hash (hex_bytes "last_mem_hash_hex")

(* Local canonical Plutus Data CBOR encoder; the independent ledger
   decoder in [Cabol_kernel.Plutus_data_cbor] checks the round-trip. *)
let cbor_head buf major arg =
  let m = major lsl 5 in
  if arg < 24 then Buffer.add_char buf (Char.chr (m lor arg))
  else if arg < 256 then begin
    Buffer.add_char buf (Char.chr (m lor 24));
    Buffer.add_char buf (Char.chr arg)
  end
  else if arg < 65536 then begin
    Buffer.add_char buf (Char.chr (m lor 25));
    Buffer.add_char buf (Char.chr (arg lsr 8));
    Buffer.add_char buf (Char.chr (arg land 0xff))
  end
  else if arg < 4294967296 then begin
    Buffer.add_char buf (Char.chr (m lor 26));
    Buffer.add_char buf (Char.chr ((arg lsr 24) land 0xff));
    Buffer.add_char buf (Char.chr ((arg lsr 16) land 0xff));
    Buffer.add_char buf (Char.chr ((arg lsr 8) land 0xff));
    Buffer.add_char buf (Char.chr (arg land 0xff))
  end
  else failwith "CBOR head overflow"

let rec cbor_encode buf = function
  | U.I z ->
      if Z.sign z >= 0 then
        if Z.fits_int z && Z.to_int z < 4294967296 then
          cbor_head buf 0 (Z.to_int z)
        else failwith "integer too large for test encoder"
      else if Z.fits_int z && Z.to_int (Z.neg (Z.add z Z.one)) < 4294967296 then
        cbor_head buf 1 (Z.to_int (Z.neg (Z.add z Z.one)))
      else failwith "integer too large for test encoder"
  | U.B b ->
      cbor_head buf 2 (Bytes.length b);
      Buffer.add_bytes buf b
  | U.DataList xs ->
      cbor_head buf 4 (List.length xs);
      List.iter (cbor_encode buf) xs
  | U.Map kvs ->
      cbor_head buf 5 (List.length kvs);
      List.iter (fun (k, v) -> cbor_encode buf k; cbor_encode buf v) kvs
  | U.Constr (tag, fields) ->
      let t = Z.to_int tag in
      let cbor_tag =
        if t < 128 then 121 + t
        else if t < 256 then 1280 + (t - 128)
        else failwith "constr tag too large for test encoder"
      in
      cbor_head buf 6 cbor_tag;
      cbor_head buf 4 (List.length fields);
      List.iter (cbor_encode buf) fields

let cbor_hex_of_data d =
  let buf = Buffer.create 256 in
  cbor_encode buf d;
  Buffer.contents buf
  |> Bytes.of_string
  |> Bytes.to_seq |> List.of_seq
  |> List.map (fun c -> Printf.sprintf "%02x" (Char.code c))
  |> String.concat ""

let test_cbor_goldens _ =
  let roundtrip label d =
    let hex = cbor_hex_of_data d in
    match Cabol_kernel.Plutus_data_cbor.decode_hex hex with
    | Ok back -> assert_equal ~msg:label d back
    | Error e ->
        assert_failure
          (label ^ ": CBOR decode failed: "
           ^ Cabol_kernel.Plutus_data_cbor.error_to_string e ^ " hex=" ^ hex)
  in
  roundtrip "MatchDatum" datum_active;
  roundtrip "MatchDatum Lobby" datum_lobby;
  roundtrip "TicCmd" ticcmd_ok;
  roundtrip "TicBatchRedeemer" ticbatch_ok;
  roundtrip "SettleWinner" settle_redeemer;
  roundtrip "StartMatch" start_ok;
  (* Pinned goldens, hand-derived from the Plutus Data CBOR rules. *)
  assert_equal "d87b80" (cbor_hex_of_data (uC 2 []));
  assert_equal "d87985000a22186400" (cbor_hex_of_data ticcmd_ok);
  (match Cabol_kernel.Plutus_data_cbor.decode_hex "d87b80" with
   | Ok d -> assert_equal (uC 2 []) d
   | Error e ->
       assert_failure (Cabol_kernel.Plutus_data_cbor.error_to_string e))

(* ------------------------------------------------------------------ *)
(* Compiles.                                                           *)
(* ------------------------------------------------------------------ *)

let artifacts_of ~label outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some a -> a
  | None ->
      assert_failure
        (label ^ ": compilation failed:\n" ^ diag_text outcome.diagnostics)

let result_artifacts_of ~label = function
  | Ok out -> artifacts_of ~label out
  | Error ds -> assert_failure (label ^ ": " ^ diag_text ds)

let compile_cabol ~cli source =
  let prog =
    match Cabol_parser.Parse.parse_string ~filename:"escrow_settlement.cabol" source with
    | Ok p -> p
    | Error e -> assert_failure (Cabol_parser.Parse.format_error e)
  in
  let errors =
    match Cabol_validation.Validator.validate_program prog with
    | Cabol_validation.Validator.Valid -> []
    | Cabol_validation.Validator.Invalid issues ->
        List.filter
          (fun (e : Cabol_validation.Validator.validation_error) ->
            e.severity = Cabol_validation.Validator.Error)
          issues
  in
  (if errors <> [] then
     assert_failure
       (String.concat "\n"
          (List.map
             (fun (e : Cabol_validation.Validator.validation_error) ->
               e.code ^ ": " ^ e.message)
             errors)));
  let cps = Cir_fixture.lower ~check_cli:cli prog in
  let field_info = Cabol_cps.Field_analysis.analyze_program prog cps in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps;
      source_files = [];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    {
      (Cabol_backend.Backend_config.default ()) with
      Cabol_backend.Backend_config.optimization = O.O3;
    }
  in
  artifacts_of ~label:"cabol"
    (Cabol_backend.Compile.compile_from_cps config input)

let compile_pascard ~checks source =
  artifacts_of ~label:"pascard"
    (Cabol_pascard.Pascard.compile_source_with ~requested_optimization:O.O3
       ~cabol_checks:checks ~filename:(example "match_lobby.pascard") source)

let compile_cardalog ~checks source =
  result_artifacts_of ~label:"cardalog"
    (Cabol_cardalog.Cardalog.compile_source ~requested_optimization:O.O3
       ~cabol_checks:checks ~filename:(example "referee_anticheat.clog") source)

let compile_cardaql ~checks source =
  result_artifacts_of ~label:"cardaql"
    (Cabol_cardaql.Cardaql.compile_source ~requested_optimization:O.O3
       ~cabol_checks:checks ~path:(example "treasury_auditor.upql") source)

let compile_spada ~checks source =
  result_artifacts_of ~label:"spada"
    (Cabol_spada.Spada.compile_source ~requested_optimization:O.O3
       ~cabol_checks:checks ~path:(example "payout_invariants.ada") source)

let compile_uplc ~checks source =
  artifacts_of ~label:"uplc"
    (Cabol_uplc_c.Uplc_c.compile_source_with ~requested_optimization:O.O3
       ~cabol_checks:checks ~filename:(example "ticbatch_codec.upc")
       ~include_dirs:[ "examples/uplc_c" ] source)

type compiled = {
  name : string;
  checked : Cabol_backend.Backend_artifacts.t;
  unchecked : Cabol_backend.Backend_artifacts.t;
}

let compile_all () =
  let escrow = read_file (example "escrow_settlement.cabol") in
  let lobby = read_file (example "match_lobby.pascard") in
  let referee = read_file (example "referee_anticheat.clog") in
  let treasury = read_file (example "treasury_auditor.upql") in
  let codec = read_file (example "ticbatch_codec.upc") in
  let payout = read_file (example "payout_invariants.ada") in
  [
    {
      name = "escrow_settlement.cabol";
      checked = compile_cabol ~cli:checked_cli escrow;
      unchecked = compile_cabol ~cli:unchecked_cli escrow;
    };
    {
      name = "match_lobby.pascard";
      checked = compile_pascard ~checks:checked_policy lobby;
      unchecked = compile_pascard ~checks:unchecked_policy lobby;
    };
    {
      name = "referee_anticheat.clog";
      checked = compile_cardalog ~checks:checked_policy referee;
      unchecked = compile_cardalog ~checks:unchecked_policy referee;
    };
    {
      name = "treasury_auditor.upql";
      checked = compile_cardaql ~checks:checked_policy treasury;
      unchecked = compile_cardaql ~checks:unchecked_policy treasury;
    };
    {
      name = "ticbatch_codec.upc";
      checked = compile_uplc ~checks:checked_policy codec;
      unchecked = compile_uplc ~checks:unchecked_policy codec;
    };
    {
      name = "payout_invariants.ada";
      checked = compile_spada ~checks:checked_policy payout;
      unchecked = compile_spada ~checks:unchecked_policy payout;
    };
  ]

let by_name name all = List.find (fun c -> c.name = name) all

(* ------------------------------------------------------------------ *)
(* Evaluation: Eval_reference and pluc must agree.                     *)
(* ------------------------------------------------------------------ *)

let pluc_available () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let run_pluc arts ctx =
  if not (pluc_available ()) then
    assert_failure "pluc is required (run under nix develop)";
  match
    Pluc.with_temp_files ~prefix:"hydra_doom_" (fun input _ ->
        match Pluc.try_write_text input arts.Cabol_backend.Backend_artifacts.uplc_text with
        | Error e -> Error e
        | Ok () -> (
            let argv =
              [| "pluc"; "--arg"; Pluc.data_constant ctx; input |]
            in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error f -> Error (Pluc.contained_failure_message f)
            | Ok r -> Ok r))
  with
  | Error e -> assert_failure ("pluc setup failed: " ^ e)
  | Ok r -> r

let verdict_of_pluc ~label result =
  let output =
    Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr
  in
  match result.Pluc.status with
  | Pluc.Exited 0 ->
      assert_bool (label ^ ": pluc accept must return unit: " ^ output)
        (contains output "(con unit ())");
      true
  | Pluc.Exited _ ->
      assert_bool
        (label ^ ": pluc reject must be a script failure: " ^ output)
        (contains output "Encountered error term"
         || contains output "empty list"
         || contains output "Case out of bounds"
         || (contains output "Type mismatch:"
             && List.exists (contains output)
                  [ "unIData("; "unBData("; "unListData("; "unMapData(";
                    "unConstrData(" ]));
      false
  | _ -> assert_failure (label ^ ": pluc abnormal termination: " ^ output)

let eval_both ~label arts ctx ~expected =
  let reference = Eval.evaluate_validator_with_data arts ctx in
  let ref_ok =
    match reference with
    | Eval.Success (Eval.VConst U.Unit) -> true
    | Eval.Failure _ -> false
    | other ->
        assert_failure
          (label ^ ": unexpected Eval_reference outcome "
           ^ Eval.string_of_outcome other)
  in
  assert_equal ~msg:(label ^ ": Eval_reference verdict")
    ~printer:string_of_bool expected ref_ok;
  let pluc_result = run_pluc arts ctx in
  let pluc_ok = verdict_of_pluc ~label pluc_result in
  assert_equal ~msg:(label ^ ": pluc/Eval_reference parity")
    ~printer:string_of_bool ref_ok pluc_ok;
  pluc_result

let test_sizes_and_budgets _ =
  let all = compile_all () in
  List.iter
    (fun c ->
      List.iter
        (fun (track, arts) ->
          match Cabol_backend.Cli_eval.flat_bytes arts with
          | None -> assert_failure (c.name ^ "/" ^ track ^ ": no flat bytes")
          | Some n ->
              Printf.printf "hydra_doom flat %s [%s] = %d bytes\n" c.name track n;
              assert_bool
                (Printf.sprintf "%s [%s] flat %d exceeds 16384" c.name track n)
                (n <= 16384))
        [ ("checked", c.checked); ("unchecked", c.unchecked) ])
    all

let test_atomic_happy _ =
  let all = compile_all () in
  let escrow = by_name "escrow_settlement.cabol" all in
  let lobby = by_name "match_lobby.pascard" all in
  let referee = by_name "referee_anticheat.clog" all in
  let treasury = by_name "treasury_auditor.upql" all in
  let codec = by_name "ticbatch_codec.upc" all in
  let cases =
    [
      ( "escrow/happy", escrow,
        spending_ctx ~outputs:outputs_happy ~redeemer:settle_redeemer
          ~datum:datum_active );
      ( "lobby/happy", lobby,
        spending_ctx ~outputs:outputs_happy ~redeemer:start_ok ~datum:datum_lobby );
      ( "referee/happy", referee,
        rewarding_ctx ~outputs:outputs_happy ~redeemer:ticbatch_ok );
      ( "treasury/happy", treasury,
        rewarding_ctx ~outputs:outputs_happy ~redeemer:ticbatch_ok );
      ( "codec/happy", codec,
        rewarding_ctx ~outputs:outputs_happy ~redeemer:ticbatch_ok );
    ]
  in
  List.iter
    (fun (label, c, ctx) ->
      List.iter
        (fun (track, arts) ->
          let result =
            eval_both ~label:(label ^ "/" ^ track) arts ctx ~expected:true
          in
          if track = "checked" then begin
            let output =
              Bytes.to_string result.Pluc.stdout
              ^ Bytes.to_string result.Pluc.stderr
            in
            match Pluc.cost_line_of_output output with
            | None ->
                assert_failure (label ^ ": pluc printed no cost line: " ^ output)
            | Some cost ->
                Printf.printf "hydra_doom pluc %s cpu=%d mem=%d\n" label
                  cost.Pluc.cpu cost.Pluc.mem;
                assert_bool (label ^ ": cpu exceeds per-tx limit")
                  (cost.Pluc.cpu <= 10_000_000_000);
                assert_bool (label ^ ": mem exceeds per-tx limit")
                  (cost.Pluc.mem <= 14_000_000)
          end)
        [ ("checked", c.checked); ("unchecked", c.unchecked) ])
    cases

let test_tamper _ =
  let all = compile_all () in
  let escrow = by_name "escrow_settlement.cabol" all in
  let lobby = by_name "match_lobby.pascard" all in
  let referee = by_name "referee_anticheat.clog" all in
  let treasury = by_name "treasury_auditor.upql" all in
  let codec = by_name "ticbatch_codec.upc" all in
  let reject label c ctx =
    List.iter
      (fun (track, arts) ->
        ignore
          (eval_both ~label:(label ^ "/" ^ track) arts ctx ~expected:false))
      [ ("checked", c.checked) ]
    (* Tamper rejection is asserted on the checked track; the
       unchecked track is compiled and size-checked above. *)
  in
  reject "referee/forwardmove127" referee
    (rewarding_ctx ~outputs:outputs_happy ~redeemer:ticbatch_badcmd);
  reject "lobby/wrong-wad" lobby
    (spending_ctx ~outputs:outputs_happy ~redeemer:start_badwad ~datum:datum_lobby);
  reject "escrow/conservation-shortfall" escrow
    (spending_ctx ~outputs:outputs_short ~redeemer:settle_short ~datum:datum_active);
  reject "treasury/conservation-shortfall" treasury
    (rewarding_ctx ~outputs:outputs_short ~redeemer:ticbatch_ok);
  reject "codec/bad-hash-length" codec
    (rewarding_ctx ~outputs:outputs_happy ~redeemer:ticbatch_badhash);
  reject "codec/zero-tic-count" codec
    (rewarding_ctx ~outputs:outputs_happy ~redeemer:ticbatch_zerocount)

let test_purposes _ =
  let all = compile_all () in
  let escrow = by_name "escrow_settlement.cabol" all in
  let lobby = by_name "match_lobby.pascard" all in
  let referee = by_name "referee_anticheat.clog" all in
  let treasury = by_name "treasury_auditor.upql" all in
  let codec = by_name "ticbatch_codec.upc" all in
  (* Spending validators must reject a Rewarding ScriptInfo and
     rewarding validators must reject a Spending ScriptInfo. *)
  ignore
    (eval_both ~label:"escrow/rewarding-info" escrow.checked
       (rewarding_ctx ~outputs:outputs_happy ~redeemer:settle_redeemer)
       ~expected:false);
  ignore
    (eval_both ~label:"lobby/rewarding-info" lobby.checked
       (rewarding_ctx ~outputs:outputs_happy ~redeemer:start_ok)
       ~expected:false);
  let spending_redeemer_ctx =
    spending_ctx ~outputs:outputs_happy ~redeemer:ticbatch_ok ~datum:datum_active
  in
  ignore
    (eval_both ~label:"referee/spending-info" referee.checked
       spending_redeemer_ctx ~expected:false);
  ignore
    (eval_both ~label:"treasury/spending-info" treasury.checked
       spending_redeemer_ctx ~expected:false);
  ignore
    (eval_both ~label:"codec/spending-info" codec.checked spending_redeemer_ctx
       ~expected:false)

let test_spada_payout _ =
  let all = compile_all () in
  let payout = by_name "payout_invariants.ada" all in
  (* Settle_Winner happy path on the canonical schema contexts:
     winner signed, paid in full, payout + fee = pot. *)
  let happy_ctx =
    spending_ctx ~outputs:outputs_happy ~redeemer:settle_redeemer
      ~datum:datum_active
  in
  List.iter
    (fun (track, arts) ->
      ignore
        (eval_both ~label:("spada-payout/happy/" ^ track) arts happy_ctx
           ~expected:true))
    [ ("checked", payout.checked); ("unchecked", payout.unchecked) ];
  (* Tamper: payout + fee short of the pot must reject (checked track). *)
  ignore
    (eval_both ~label:"spada-payout/conservation-shortfall" payout.checked
       (spending_ctx ~outputs:outputs_short ~redeemer:settle_short
          ~datum:datum_active)
       ~expected:false);
  (* Purpose: a Spending validator rejects Rewarding ScriptInfo. *)
  ignore
    (eval_both ~label:"spada-payout/rewarding-info" payout.checked
       (rewarding_ctx ~outputs:outputs_happy ~redeemer:settle_redeemer)
       ~expected:false)

(* ------------------------------------------------------------------ *)
(* Live uplcrane execution (Karda + AdaBasic, uplcrane-v1-ext).        *)
(* ------------------------------------------------------------------ *)

let uplcrane_default =
  "/Users/angerman/Projects/zw3rk/uplcrane/target/release/uplcrane"

let uplcrane_bin () =
  match Sys.getenv_opt "UPLCRANE_BIN" with
  | Some p ->
      if Sys.file_exists p then p
      else assert_failure ("UPLCRANE_BIN=" ^ p ^ " is set but missing")
  | None ->
      if Sys.file_exists uplcrane_default then uplcrane_default
      else begin
        skip_if true "uplcrane binary not found";
        assert_failure "unreachable: skip_if raises"
      end

let run_capture argv =
  let out_path = Filename.temp_file "hydra_doom_" ".out" in
  let pid = Unix.fork () in
  if pid = 0 then begin
    let fd =
      Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o644
    in
    Unix.dup2 fd Unix.stdout;
    Unix.dup2 fd Unix.stderr;
    (try Unix.execvp (Array.get argv 0) argv with Unix.Unix_error _ -> ());
    exit 127
  end;
  let deadline = Unix.gettimeofday () +. 60.0 in
  let rec wait () =
    match Unix.waitpid [ Unix.WNOHANG ] pid with
    | 0, _ ->
        if Unix.gettimeofday () > deadline then begin
          Unix.kill pid Sys.sigkill;
          ignore (Unix.waitpid [] pid);
          assert_failure "subprocess timed out after 60s"
        end;
        Unix.sleepf 0.05;
        wait ()
    | _, status -> status
  in
  let status = wait () in
  (status, In_channel.with_open_bin out_path In_channel.input_all)

let exit_code_of = function Unix.WEXITED c -> c | _ -> -1

let eval_uplcrane_live ~label text expected =
  let path = Filename.temp_file "hydra_doom_uplc_" ".uplc" in
  Out_channel.with_open_bin path (fun oc -> output_string oc text);
  let status, out = run_capture [| uplcrane_bin (); "eval"; path; "--engine"; "fast" |] in
  assert_equal ~msg:(label ^ ": uplcrane eval failed: " ^ out) 0 (exit_code_of status);
  match FF.parse_uplcrane_eval_output out with
  | Ok inner ->
      Printf.printf "hydra_doom uplcrane %s -> %s\n" label inner;
      assert_equal ~msg:(label ^ ": uplcrane result") expected inner
  | Error e ->
      assert_failure (Printf.sprintf "%s: cannot parse uplcrane output %S: %s" label out e)

(** Wave 4A defect 2b: the AdaBasic foreign route lowers real
    structured control flow. Each program would give a different
    answer under the old flattening interpreter (all arms/bodies
    executed sequentially): [IF] taken-arm only, [FOR] exact
    iteration count with loop-variable updates, and symbolic
    [SELECT CASE] merging (untaken arm never executes). *)
let ffi_compile ~label src =
  (result_artifacts_of ~label
     (Cabol_adabasic.Adabasic.compile ~filename:(label ^ ".abas") src))
    .uplc_text

let test_ffi_control_flow _ =
  let hdr =
    "OPTION TARGET UPLCRANE_V1_EXT\n\
     DECLARE FUNCTION CAbs LIB \"\" ALIAS \"abs\" (BYVAL x AS LONG) AS LONG\n"
  in
  let if_src =
    hdr
    ^ "DIM Score AS LONG\nScore = 0\nIF 3 > 2 THEN\n  Score = 10\nELSE\n  Score = 99\nEND IF\nScore = Score + CAbs(-1)\n"
  in
  eval_uplcrane_live ~label:"ffi-if" (ffi_compile ~label:"ffi-if" if_src)
    "Constant(Integer(11))";
  let for_src =
    hdr
    ^ "DIM Score AS LONG\nDIM I AS LONG\nScore = 0\nFOR I = 1 TO 4\n  Score = Score + I\nNEXT I\nScore\n"
  in
  eval_uplcrane_live ~label:"ffi-for" (ffi_compile ~label:"ffi-for" for_src)
    "Constant(Integer(10))";
  let sel_src =
    hdr
    ^ "DIM Score AS LONG\nDIM V AS LONG\nV = CAbs(-5)\nSELECT CASE V\n  CASE 5\n    Score = 1\n  CASE ELSE\n    Score = 2\nEND SELECT\nScore\n"
  in
  eval_uplcrane_live ~label:"ffi-select"
    (ffi_compile ~label:"ffi-select" sel_src) "Constant(Integer(1))"

let test_uplcrane_live _ =
  let karda_src = read_file (example "telemetry_forensics.karda") in
  let karda_text =
    (result_artifacts_of ~label:"karda"
       (Cabol_karda.Karda.compile_source ~path:(example "telemetry_forensics.karda") karda_src))
      .uplc_text
  in
  eval_uplcrane_live ~label:"telemetry_forensics.karda" karda_text "Constant(Integer(16093))";
  let abas_src = read_file (example "match_orchestrator.abas") in
  let abas_text =
    (result_artifacts_of ~label:"adabasic"
       (Cabol_adabasic.Adabasic.compile ~filename:(example "match_orchestrator.abas") abas_src))
      .uplc_text
  in
  eval_uplcrane_live ~label:"match_orchestrator.abas" abas_text "Constant(Integer(3105))"

(* ------------------------------------------------------------------ *)
(* Blaster Lean 4 project generation.                                  *)
(* ------------------------------------------------------------------ *)

let flat_bytes_of (arts : Cabol_backend.Backend_artifacts.t) =
  match
    Cabol_uplc.Flat_encode.encode_program arts.uplc_program.version
      arts.uplc_program.term
  with
  | Some b -> b
  | None -> assert_failure "artifact cannot be encoded as Flat"

let temp_dir label =
  let base = Filename.temp_file ("hydra_doom_blaster_" ^ label ^ "_") "" in
  (try Sys.remove base with Sys_error _ -> ());
  Unix.mkdir base 0o755;
  base

let assert_project ~label dir =
  assert_bool (label ^ ": Spec.lean missing")
    (Sys.file_exists (Filename.concat dir "CabolBlaster/Spec.lean"));
  assert_bool (label ^ ": manifest.json missing")
    (Sys.file_exists (Filename.concat dir "manifest.json"))

let test_blaster _ =
  let all = compile_all () in
  (* PasCard: authentic theorem surface over the lobby source. *)
  let lobby_src = read_file (example "match_lobby.pascard") in
  let pas_theorem =
    "theorem HydraLobby for spending assume valid context \
     when signed by player1 of datum accepts;\n"
  in
  (match
     BF.extract_surface ~language:BF.Pascard
       ~filename:(example "match_lobby.pascard") (pas_theorem ^ lobby_src)
   with
   | Error msg -> assert_failure ("pascard blaster surface: " ^ msg)
   | Ok surface ->
       assert_bool "pascard blaster theorems empty" (surface.BF.theorems <> []);
       let arts = by_name "match_lobby.pascard" all in
       let dir = temp_dir "pascard" in
       BF.emit_project ~language:BF.Pascard ~contract_id:"MatchLobby"
         ~purpose:Cabol_common.Ast.Spending ~records:surface.BF.schema.records
         ~constants:surface.BF.schema.constants
         ~occurs:surface.BF.schema.txinfo_bounds ~theorems:surface.BF.theorems
         ~uplc_text:arts.checked.uplc_text
         ~flat_bytes:(flat_bytes_of arts.checked) ~output_dir:dir
         ~prep_fuel:10000 ~solver_timeout:10 ();
       assert_project ~label:"pascard" dir);
  (* CardaLog: Hoorn-style theorem clause over the referee source. *)
  let clog_src = read_file (example "referee_anticheat.clog") in
  let clog_theorem =
    "theorem(HydraReferee, rewarding) :- redeemer_field(start_gametic, ge, 0), accepts.\n"
  in
  (match
     BF.extract_surface ~language:BF.Cardalog
       ~filename:(example "referee_anticheat.clog") (clog_theorem ^ clog_src)
   with
   | Error msg -> assert_failure ("cardalog blaster surface: " ^ msg)
   | Ok surface ->
       assert_bool "cardalog blaster theorems empty" (surface.BF.theorems <> []);
       let arts = by_name "referee_anticheat.clog" all in
       let dir = temp_dir "cardalog" in
       let schema =
         BF.augment_schema ~datum_record:"match_datum" ~redeemer_record:"ticbatch"
           surface.BF.schema surface.BF.theorems
       in
       BF.emit_project ~language:BF.Cardalog ~contract_id:"RefereeAnticheat"
         ~purpose:Cabol_common.Ast.Rewarding ~records:schema.BF.records
         ~constants:schema.BF.constants
         ~occurs:surface.BF.schema.txinfo_bounds ~theorems:surface.BF.theorems
         ~uplc_text:arts.checked.uplc_text
         ~flat_bytes:(flat_bytes_of arts.checked) ~output_dir:dir
         ~prep_fuel:10000 ~solver_timeout:10 ();
       assert_project ~label:"cardalog" dir);
  (* CABOL: THEOREM in the VERIFICATION DIVISION, parsed by CABOL. *)
  let escrow_src = read_file (example "escrow_settlement.cabol") in
  let prog =
    match
      Cabol_parser.Parse.parse_string ~filename:(example "escrow_settlement.cabol") escrow_src
    with
    | Ok p -> p
    | Error e -> assert_failure (Cabol_parser.Parse.format_error e)
  in
  let cabol_theorems = prog.Cabol_common.Ast.verification.node.blaster_theorems in
  assert_bool "cabol blaster theorems empty" (cabol_theorems <> []);
  let escrow = by_name "escrow_settlement.cabol" all in
  let cabol_dir = temp_dir "cabol" in
  Cabol_blaster.Blaster_gen.generate_with_prep_fuel ~program:prog
    ~uplc_text:escrow.checked.uplc_text
    ~flat_bytes:(flat_bytes_of escrow.checked) ~output_dir:cabol_dir
    ~prep_fuel:10000 ~solver_timeout:10;
  assert_project ~label:"cabol" cabol_dir;
  (* uplC: #pragma blaster invariant over the codec source. *)
  let codec_src = read_file (example "ticbatch_codec.upc") in
  let ast =
    match
      Cabol_uplc_c.Uplc_c.parse_source ~filename:(example "ticbatch_codec.upc")
        ~include_dirs:[ "examples/uplc_c" ] codec_src
    with
    | Ok a -> a
    | Error d -> assert_failure (D.to_string d)
  in
  (match Cabol_uplc_c.Uplc_c_pragmas.blaster ast with
   | Error d -> assert_failure (D.to_string d)
   | Ok (purpose, records, theorems) ->
       assert_bool "uplc blaster theorems empty" (theorems <> []);
       let arts = by_name "ticbatch_codec.upc" all in
       let dir = temp_dir "uplc" in
       (try
          BF.emit_project ~language:BF.Uplc_c ~contract_id:"TicbatchCodec"
            ~purpose ~records ~constants:[] ~occurs:[] ~theorems
            ~uplc_text:arts.checked.uplc_text
            ~flat_bytes:(flat_bytes_of arts.checked) ~output_dir:dir
            ~prep_fuel:10000 ~solver_timeout:10 ();
          assert_project ~label:"uplc" dir
        with Failure msg ->
          (* Documented upstream limitation (see v09_m3_report.md):
             field-operand invariants over a REWARDING redeemer record
             are refused by theorem validation ("field ... OF r was
             not found in the declared theorem linkage records"),
             identically through the uplcc CLI. Literal-operand
             invariants emit cleanly. Assert the precise failure
             mode instead of weakening the invariant to a literal. *)
          assert_bool
            (Printf.sprintf "uplc blaster unexpected failure: %s" msg)
            (contains msg "was not found in the declared theorem linkage records")));
  (* CardaQL: BLASTER INVARIANT compiled to obligations. *)
  let treasury_src = read_file (example "treasury_auditor.upql") in
  let module_ast =
    Cabol_cardaql.Cardaql_parse.parse_module
      ~path:(example "treasury_auditor.upql") treasury_src
  in
  let invariants = module_ast.validator.invariants in
  assert_bool "cardaql blaster invariants empty" (invariants <> []);
  let compile_module m =
    let program =
      match Cabol_cardaql.Cardaql_lower.program_of_module m with
      | Ok p -> p
      | Error ds -> assert_failure (diag_text ds)
    in
    let config =
      {
        (Cabol_backend.Backend_config.default ()) with
        Cabol_backend.Backend_config.language_id = "cardaql";
        language_version = "0.8.0";
        optimization = O.O3;
      }
    in
    let out =
      match Cabol_backend.Cardano_ir_lower.compile config program with
      | Ok o -> o
      | Error ds -> assert_failure (diag_text ds)
    in
    let arts = artifacts_of ~label:"cardaql-blaster" out in
    (arts.uplc_text, flat_bytes_of arts)
  in
  let purpose =
    match module_ast.validator.purpose with
    | Cabol_kernel.Script_context.Spending -> Cabol_common.Ast.Spending
    | Cabol_kernel.Script_context.Rewarding -> Cabol_common.Ast.Rewarding
    | Cabol_kernel.Script_context.Minting -> Cabol_common.Ast.Minting
    | Cabol_kernel.Script_context.Certifying -> Cabol_common.Ast.Certifying
    | Cabol_kernel.Script_context.Voting -> Cabol_common.Ast.Voting
    | Cabol_kernel.Script_context.Proposing -> Cabol_common.Ast.Proposing
  in
  let validator = compile_module module_ast in
  let compiled_invariants =
    List.map
      (fun (invariant : Cabol_cardaql.Cardaql_ast.assertion) ->
        let predicate =
          {
            module_ast with
            validator =
              {
                module_ast.validator with
                assertions = [ invariant ];
                invariants = [];
              };
          }
        in
        let text, flat = compile_module predicate in
        (invariant.label, text, flat))
      invariants
  in
  let ql_dir = temp_dir "cardaql" in
  BF.emit_compiled_invariants ~language:BF.Cardaql ~purpose
    ~validator ~invariants:compiled_invariants ~prep_fuel:10000
    ~solver_timeout:10 ~output_dir:ql_dir;
  assert_bool "cardaql blaster manifest missing"
    (Sys.file_exists (Filename.concat ql_dir "manifest.json"))

let suite =
  "hydra-doom" >::: [
    "schema" >:: test_schema;
    "cbor-goldens" >:: test_cbor_goldens;
    "sizes" >:: test_sizes_and_budgets;
    "atomic-happy" >:: test_atomic_happy;
    "tamper-rejects" >:: test_tamper;
    "scriptinfo-purposes" >:: test_purposes;
    "spada-payout" >:: test_spada_payout;
    "uplcrane-live" >:: test_uplcrane_live;
    "ffi-control-flow" >:: test_ffi_control_flow;
    "blaster-generation" >:: test_blaster;
  ]

let () = run_test_tt_main suite


