(** RB-01 — enrolled bounds and purpose matrix for the ten production-census
    Karda routes.

    Every dynamic verdict in this suite is produced by the real pluc
    evaluator executing the bytes read back from the installed pretty UPLC
    file — never by the in-tree host reference evaluator, and never from an
    in-memory direct artifact.

    Sections:

    - census oracle: the production census still selects exactly the ten
      audited sources (id, path, role, route identity);
    - installed/direct identity: the installed five-output CLI publication
      and {!Surface.compile_located_for_output} on the same bytes agree
      byte-for-byte, the blueprint re-validates from the same inputs, and
      the map names the actual paths;
    - dynamic bound matrix: signatories (40), FC05 outputs (4 + Cancel
      control), FC04 inputs (4) and policies (4 + inner-map semantic
      negative), FC00 noninterference (4);
    - purpose matrix: one correct-purpose positive per route and fifty
      wrong-purpose executions built from {!Enrolled_sc_fragment.purpose_shapes};
    - source-purpose mutants: ten located single-token source mutations;
    - a no-op control proving every mutation helper changes exactly the
      intended field. *)

open OUnit2

module Suite = Public_compile_profile_suite
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module E = Cabol_backend.Enrolled_sc_fragment
module K = Cabol_kernel.Script_context

let project_root = Suite.project_root
let read = Suite.read
let write = Suite.write
let sanitize_route route = String.map (fun c -> if c = '/' then '-' else c) route
let with_temp_dir = Suite.with_temp_dir
let outputs = Suite.outputs
let run_compile = Suite.run_compile
let occurrence_count = Suite.occurrence_count
let replace_once = Suite.replace_once
let pluc_flat_encode = Suite.pluc_flat_encode

(* ------------------------------------------------------------------ *)
(* Counters — printed once at the end; asserted against the WO matrix. *)

let identities = ref 0
let signatory_count = ref 0
let output_count = ref 0
let cancel_count = ref 0
let input_count = ref 0
let policy_count = ref 0
let policy_inner_count = ref 0
let noninterference_count = ref 0
let purpose_positive_count = ref 0
let purpose_wrong_count = ref 0
let mutant_diagnosed_count = ref 0
let mutant_compiled_count = ref 0

(* ------------------------------------------------------------------ *)
(* Census oracle — the dispatch-base audit table, not a replacement
   registry. The production census remains the authority; this table only
   fails the test when the census drifts. *)

let oracle =
  [
    ("FC00/always-accept", "source-038", "primary",
     "examples/family/contracts/FC00-always-accept/karda/port.karda");
    ("FC01/claim", "source-047", "claim",
     "examples/family/contracts/FC01-vesting/karda/claim.karda");
    ("FC01/port", "source-048", "port",
     "examples/family/contracts/FC01-vesting/karda/port.karda");
    ("FC01/refund", "source-049", "refund",
     "examples/family/contracts/FC01-vesting/karda/refund.karda");
    ("FC02/hello-owner", "source-056", "primary",
     "examples/family/contracts/FC02-hello-owner/karda/port.karda");
    ("FC03/multisig-threshold", "source-061", "primary",
     "examples/family/contracts/FC03-multisig-threshold/karda/port.karda");
    ("FC04/nft-mint-one-shot", "source-066", "primary",
     "examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda");
    ("FC05/vault-claim-cancel", "source-077", "action-dispatch",
     "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda");
    ("FC06/htlc-hashlock", "source-088", "action-dispatch",
     "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda");
    ("FC07/gift-simple", "source-094", "primary",
     "examples/family/contracts/FC07-gift-simple/karda/port.karda");
  ]

let census_fail location message =
  assert_failure ("production census at " ^ location ^ ": " ^ message)

(* (route, selected source id, selected role, absolute path) — same
   selection shape as the l4 public route runner. *)
let census_routes () : (string * string * string * string) list =
  let json =
    match Yojson.Safe.from_file Suite.coverage_path with
    | `Assoc fields -> fields
    | _ -> census_fail "$" "root must be an object"
  in
  let field name =
    match List.assoc_opt name json with
    | Some value -> value
    | None -> census_fail name "missing field"
  in
  let list_of location = function
    | `List values -> values
    | _ -> census_fail location "expected an array"
  in
  let string_of location = function
    | `String value -> value
    | _ -> census_fail location "expected a string"
  in
  let paths = Hashtbl.create 64 in
  field "source_rows" |> list_of "$.source_rows"
  |> List.iteri (fun index row ->
         match list_of (Printf.sprintf "$.source_rows[%d]" index) row with
         | id :: path :: _ ->
             Hashtbl.replace paths
               (string_of "source id" id)
               (string_of "source path" path)
         | _ -> census_fail (Printf.sprintf "$.source_rows[%d]" index) "shape");
  field "implementation_rows" |> list_of "$.implementation_rows"
  |> List.filter_map (fun row ->
         match list_of "$.implementation_rows[]" row with
         | policy :: language :: variant :: bindings :: _
           when String.equal (string_of "language" language) "Karda" ->
             let route =
               string_of "policy" policy ^ "/" ^ string_of "variant" variant
             in
             let bindings =
               list_of "bindings" bindings
               |> List.map (fun binding ->
                      match list_of "binding" binding with
                      | id :: role :: _ ->
                          ( string_of "binding id" id,
                            string_of "binding role" role )
                      | _ -> census_fail (route ^ " bindings") "shape")
             in
             let selected =
               match bindings with
               | [ only ] -> only
               | _ -> (
                   match
                     List.filter
                       (fun (_id, role) -> String.equal role "action-dispatch")
                       bindings
                   with
                   | [ dispatch ] -> dispatch
                   | _ ->
                       census_fail (route ^ ".source_bindings")
                         "a multi-source route needs exactly one \
                          action-dispatch binding")
             in
             let (id, role) = selected in
             let relative =
               match Hashtbl.find_opt paths id with
               | Some path -> path
               | None -> census_fail "source_rows" ("unknown source " ^ id)
             in
             Some (route, id, role, Filename.concat project_root relative)
         | _ -> None)

(* Count lines that BEGIN with `keyword:` — a declaration, not a comment
   that merely contains the word. *)
let declaration_count ~keyword text =
  String.split_on_char '\n' text
  |> List.fold_left
       (fun count line ->
         let trimmed = String.trim line in
         if
           String.length trimmed > String.length keyword + 1
           && String.sub trimmed 0 (String.length keyword + 1)
              = (keyword ^ ":")
         then count + 1
         else count)
       0

let expected_purpose route =
  if String.equal route "FC04/nft-mint-one-shot" then K.Minting
  else K.Spending

let route_accept_cases =
  [
    ("FC00/always-accept", "fc00-accept");
    ("FC01/claim", "fc01-claim-accept");
    ("FC01/port", "fc01-claim-accept");
    ("FC01/refund", "fc01-refund-accept");
    ("FC02/hello-owner", "fc02-accept");
    ("FC03/multisig-threshold", "fc03-accept");
    ("FC04/nft-mint-one-shot", "fc04-accept");
    ("FC05/vault-claim-cancel", "fc05-claim-accept");
    ("FC06/htlc-hashlock", "fc06-claim-accept");
    ("FC07/gift-simple", "fc07-accept");
  ]

let route_case_id route =
  match List.assoc_opt route route_accept_cases with
  | Some case_id -> case_id
  | None -> assert_failure ("no frozen accept case for " ^ route)

(* ------------------------------------------------------------------ *)
(* Frozen canonical contexts. *)

let frozen =
  Family_frozen_data.load
    (match Sys.getenv_opt "KARDA_FROZEN_SEMANTIC" with
    | Some path when Sys.file_exists path -> path
    | _ -> Filename.concat project_root "test/family/frozen_semantic_cases.json")

let frozen_case id =
  match
    List.find_opt (fun (c : Family_frozen_data.frozen_case) ->
        String.equal c.Family_frozen_data.id id)
      frozen.Family_frozen_data.semantic_cases
  with
  | Some c -> c.Family_frozen_data.input
  | None -> assert_failure ("missing frozen semantic case " ^ id)

(* ------------------------------------------------------------------ *)
(* Plutus V3 Data surgery. Every helper proves it changed exactly the
   intended field: the replacement must differ, and every sibling field
   must stay structurally identical. A no-op mutation fails the suite. *)

let data_equal = ( = )

let z = Z.of_int

let script_context_fields ~what = function
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      (tag, txinfo, redeemer, script_info)
  | _ -> assert_failure (what ^ ": expected a 3-field ScriptContext Constr")

let txinfo_fields ~what = function
  | U.Constr (tag, fields) when List.length fields >= 9 -> (tag, fields)
  | _ -> assert_failure (what ^ ": expected a TxInfo Constr with 9+ fields")

let replace_script_context_field ~what ~index value context =
  let (tag, txinfo, redeemer, script_info) =
    script_context_fields ~what context
  in
  let before = [ txinfo; redeemer; script_info ] in
  (match List.nth_opt before index with
  | None -> assert_failure (what ^ ": no such ScriptContext field")
  | Some old ->
      if data_equal old value then
        assert_failure
          (what ^ ": no-op mutation — replacement equals the original field"));
  let after = Suite.replace_at index value before in
  List.iteri
    (fun current field ->
      if current <> index
         && not (data_equal field (List.nth before current)) then
        assert_failure
          (what ^ ": mutation leaked into an unrelated ScriptContext field"))
    after;
  U.Constr (tag, after)

let txinfo_field ~what ~index context =
  let (_, txinfo, _, _) = script_context_fields ~what context in
  let (_, fields) = txinfo_fields ~what txinfo in
  match List.nth_opt fields index with
  | Some value -> value
  | None -> assert_failure (what ^ ": no such TxInfo field")

let replace_txinfo_field ~what ~index value context =
  let (outer, txinfo, redeemer, script_info) =
    script_context_fields ~what context
  in
  let (tag, fields) = txinfo_fields ~what txinfo in
  (match List.nth_opt fields index with
  | None -> assert_failure (what ^ ": no such TxInfo field")
  | Some old ->
      if data_equal old value then
        assert_failure
          (what ^ ": no-op mutation — replacement equals the original field"));
  let after = Suite.replace_at index value fields in
  List.iteri
    (fun current field ->
      if current <> index
         && not (data_equal field (List.nth fields current)) then
        assert_failure
          (what ^ ": mutation leaked into an unrelated TxInfo field"))
    after;
  U.Constr (outer, [ U.Constr (tag, after); redeemer; script_info ])

let with_signatories keys context =
  replace_txinfo_field ~what:"signatories" ~index:P.TxInfo.signatories
    (U.DataList (List.map (fun key -> U.B (Bytes.of_string key)) keys))
    context

let with_outputs outs context =
  replace_txinfo_field ~what:"outputs" ~index:P.TxInfo.outputs
    (U.DataList outs) context

let with_inputs ins context =
  replace_txinfo_field ~what:"inputs" ~index:P.TxInfo.inputs
    (U.DataList ins) context

let with_mint mint context =
  replace_txinfo_field ~what:"mint" ~index:P.TxInfo.mint mint context

let with_script_info script_info context =
  replace_script_context_field ~what:"script_info"
    ~index:P.ScriptContext.script_info_idx script_info context

(* Spending datum of a canonical Spending context (Just datum). *)
let spending_datum ~what context =
  let (_, _, _, script_info) = script_context_fields ~what context in
  match script_info with
  | U.Constr (_, [ _ref; U.Constr (_, [ datum ]) ]) -> datum
  | _ ->
      assert_failure (what ^ ": expected Spending ScriptInfo with Just datum")

let datum_key ~what ~index context =
  match spending_datum ~what context with
  | U.Constr (_, fields) -> (
      match List.nth_opt fields index with
      | Some (U.B bytes) -> Bytes.to_string bytes
      | _ -> assert_failure (what ^ ": datum field is not a bytestring"))
  | _ -> assert_failure (what ^ ": datum is not a Constr")

let signatory_key ~what ~index context =
  match txinfo_field ~what ~index:P.TxInfo.signatories context with
  | U.DataList items -> (
      match List.nth_opt items index with
      | Some (U.B bytes) -> Bytes.to_string bytes
      | _ -> assert_failure (what ^ ": signatory is not a bytestring"))
  | _ -> assert_failure (what ^ ": signatories is not a list")

let outputs_of ~what context =
  match txinfo_field ~what ~index:P.TxInfo.outputs context with
  | U.DataList outs -> outs
  | _ -> assert_failure (what ^ ": outputs is not a list")

let inputs_of ~what context =
  match txinfo_field ~what ~index:P.TxInfo.inputs context with
  | U.DataList ins -> ins
  | _ -> assert_failure (what ^ ": inputs is not a list")

let mint_entries_of ~what context =
  match txinfo_field ~what ~index:P.TxInfo.mint context with
  | U.Map entries -> entries
  | _ -> assert_failure (what ^ ": mint is not a map")

let txin_txid ~what input =
  match input with
  | U.Constr (_, [ U.Constr (_, [ U.B txid; _index ]); _out ]) ->
      Bytes.to_string txid
  | _ -> assert_failure (what ^ ": expected a TxInInfo Constr")

let payment_credential ~what output =
  match output with
  | U.Constr
      ( _,
        [
          U.Constr (_, [ U.Constr (_, [ U.B key ]); _stake ]); _value; _d; _r;
        ] ) ->
      Bytes.to_string key
  | _ -> assert_failure (what ^ ": expected a TxOut with a PubKey address")

let with_output_credential ~what ~key output =
  match output with
  | U.Constr (tag, [ address; value; datum; reference ]) -> (
      match address with
      | U.Constr (atag, [ U.Constr (ctag, [ U.B old ]); stake ]) ->
          let replacement = Bytes.of_string key in
          if Bytes.equal old replacement then
            assert_failure (what ^ ": no-op credential mutation");
          U.Constr
            ( tag,
              [
                U.Constr (atag, [ U.Constr (ctag, [ U.B replacement ]); stake ]);
                value; datum; reference;
              ] )
      | _ -> assert_failure (what ^ ": unexpected address shape"))
  | _ -> assert_failure (what ^ ": expected a TxOut Constr")

let with_output_lovelace ~what ~amount output =
  let replace = function
    | U.Map [ (currency, U.Map [ (token, U.I old) ]) ] ->
        let rebuilt = U.I (z amount) in
        if Z.equal old (z amount) then
          assert_failure (what ^ ": no-op lovelace mutation");
        U.Map [ (currency, U.Map [ (token, rebuilt) ]) ]
    | _ -> assert_failure (what ^ ": expected a single-entry ADA value")
  in
  match output with
  | U.Constr (tag, [ address; value; datum; reference ]) ->
      U.Constr (tag, [ address; replace value; datum; reference ])
  | _ -> assert_failure (what ^ ": expected a TxOut Constr")

let with_input_txid ~what ~txid input =
  match input with
  | U.Constr (tag, [ U.Constr (rtag, [ U.B old; index ]); out ]) ->
      let replacement = Bytes.of_string txid in
      if Bytes.equal old replacement then
        assert_failure (what ^ ": no-op txid mutation");
      U.Constr (tag, [ U.Constr (rtag, [ U.B replacement; index ]); out ])
  | _ -> assert_failure (what ^ ": expected a TxInInfo Constr")

(* Mint value helpers: the outer policy map with per-policy inner token
   maps, as the FC04 residual walks it. *)
let mint_entry policy_hex inner = (U.B (Bytes.of_string policy_hex), inner)

let inner_one token_hex quantity =
  U.Map [ (U.B (Bytes.of_string token_hex), U.I (z quantity)) ]

let mint_of entries = U.Map entries

let mint_policy_key ~what context =
  let (_, _, _, script_info) = script_context_fields ~what context in
  match script_info with
  | U.Constr (_, [ U.B policy ]) -> Bytes.to_string policy
  | _ -> assert_failure (what ^ ": expected a Minting ScriptInfo")

(* Distinct unrelated keys. All are valid hex strings so the pluc argument
   renders a bytestring literal. *)
let unrelated_signer index = Printf.sprintf "aa%02x" index
let unrelated_ninth = "beef"
let unrelated_policy index = Printf.sprintf "dd%054d" index
let unrelated_txid = String.make 64 '3'

let distinct_all keys =
  let rec loop seen = function
    | [] -> ()
    | key :: rest ->
        if List.mem key seen || key = "" then
          assert_failure ("keys are not distinct: " ^ key);
        loop (key :: seen) rest
  in
  loop [] keys

(* ------------------------------------------------------------------ *)
(* Wrong-purpose ScriptInfo shapes, built from the shared profile. *)

let purpose_shape purpose =
  match List.find_opt (fun (p, _, _) -> p = purpose) E.purpose_shapes with
  | Some shape -> shape
  | None -> assert_failure "shared profile lost a purpose"

let purpose_tag purpose =
  let (_, tag, _) = purpose_shape purpose in
  tag

let purpose_arity purpose =
  let (_, _, arity) = purpose_shape purpose in
  arity

let script_info_of_purpose purpose : U.data =
  let fields =
    match purpose with
    | K.Minting -> [ U.B (Bytes.make 28 'p') ]
    | K.Spending ->
        [
          U.Constr (z 0, [ U.B (Bytes.make 32 't'); U.I (z 0) ]);
          U.Constr (z P.Maybe.just_tag, [ U.Constr (z 0, []) ]);
        ]
    | K.Rewarding -> [ U.Constr (z 0, [ U.B (Bytes.make 28 'r') ]) ]
    | K.Certifying -> [ U.I (z 0); U.I (z 0) ]
    | K.Voting -> [ U.Constr (z 0, [ U.I (z 0) ]) ]
    | K.Proposing -> [ U.I (z 0); U.I (z 0) ]
  in
  assert_equal ~printer:string_of_int
    ~msg:"wrong-purpose shape arity matches the shared profile"
    (purpose_arity purpose) (List.length fields);
  U.Constr (Z.of_int (purpose_tag purpose), fields)

(* ------------------------------------------------------------------ *)
(* pluc execution of installed pretty bytes. *)

type pluc_result = { status : int; stdout : string; stderr : string }

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let waitpid_nointr pid =
  let rec loop () =
    try Unix.waitpid [] pid with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_pluc ?(timeout_seconds = "25") ~pretty data : pluc_result =
  assert_bool "pluc is required for the RB-01 bounds matrix"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let argument = Cabol_backend.Pluc_process.data_constant data in
  let stdout_path = Filename.temp_file "karda-rb01-pluc" ".stdout" in
  let stderr_path = Filename.temp_file "karda-rb01-pluc" ".stderr" in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      close_noerr stdout_fd;
      close_noerr stderr_fd;
      (try Sys.remove stdout_path with Sys_error _ -> ());
      try Sys.remove stderr_path with Sys_error _ -> ())
    (fun () ->
      let argv =
        [| "pluc"; "--timeout"; timeout_seconds; "--arg"; argument; pretty |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin stdout_fd stderr_fd in
      let (_, status) = waitpid_nointr pid in
      { status = status_code status;
        stdout = read stdout_path;
        stderr = read stderr_path })

type verdict = Accept | Reject

let execute ~label ~pretty data (expected : verdict) =
  let result = run_pluc ~pretty data in
  let output = result.stdout ^ result.stderr in
  match expected with
  | Accept ->
      assert_equal ~printer:string_of_int
        ~msg:(label ^ ": pluc status (expected accept)") 0 result.status;
      assert_bool (label ^ ": accept result is unit success")
        (Suite.contains ~needle:"(con unit ())" result.stdout)
  | Reject ->
      assert_bool
        (Printf.sprintf "%s: pluc status (expected reject, got %d, output %s)"
           label result.status (String.escaped output))
        (result.status <> 0);
      (* A validator reject is a UPLC evaluation error in pluc. Anything
         else — a parse error, a missing builtin, an interpreter crash —
         is an evaluator-level failure and therefore a test error, never
         a passing Reject. *)
      assert_bool (label ^ ": rejection is an evaluation error")
        (Suite.contains ~needle:"Evaluation error" output);
      assert_bool (label ^ ": rejection is not a parse error")
        (not (Suite.contains ~needle:"Parse error" output))

(* ------------------------------------------------------------------ *)
(* Installed route artifacts, compiled once and shared by every section. *)

type route_state = {
  route : string;
  source_path : string;
  source_text : string;
  pretty : string;
  output : Suite.outputs;
}

let run_root =
  match Sys.getenv_opt "KARDA_RB01_RETAIN_DIR" with
  | Some path ->
      (* Evidence runs use a fresh exclusive directory; never replace a
         previous candidate's artifacts. *)
      Unix.mkdir path 0o700;
      path
  | None ->
      let path = Filename.temp_file "karda-rb01-" "" in
      Sys.remove path;
      Unix.mkdir path 0o700;
      at_exit (fun () -> Suite.remove_tree path);
      path

let route_states : route_state list ref = ref []

let state_of route =
  match List.find_opt (fun s -> String.equal s.route route) !route_states with
  | Some state -> state
  | None -> assert_failure ("route state missing: " ^ route)

(* ------------------------------------------------------------------ *)
(* 0. Installed profile. *)

let test_installed_bounds_profile _ =
  assert_equal ~msg:"installed S" 8 E.bounds.max_signatories;
  assert_equal ~msg:"installed O" 8 E.bounds.max_outputs;
  assert_equal ~msg:"installed I" 64 E.bounds.max_inputs;
  assert_equal ~msg:"installed P" 64 E.bounds.max_policies;
  assert_equal ~msg:"all six purposes are enrolled" 6
    (List.length E.purpose_shapes);
  let tags = List.map (fun (_, tag, _) -> tag) E.purpose_shapes in
  assert_equal ~msg:"purpose tags are distinct" (List.length tags)
    (List.length (List.sort_uniq compare tags))

(* ------------------------------------------------------------------ *)
(* 1. Census oracle. *)

let test_census_oracle _ =
  let routes = census_routes () in
  assert_equal ~msg:"authoritative Karda route count" 10 (List.length routes);
  let relative path =
    String.sub path (String.length project_root + 1)
      (String.length path - String.length project_root - 1)
  in
  List.iter2
    (fun (aroute, aid, arole, apath) (oroute, oid, orole, opath) ->
      assert_equal ~msg:"route identity" oroute aroute;
      assert_equal ~msg:(aroute ^ " selected source id") oid aid;
      assert_equal ~msg:(aroute ^ " selected source role") orole arole;
      assert_equal ~msg:(aroute ^ " selected source path") opath
        (relative apath))
    routes oracle;
  (* Cross-check against the installed public-profile suite's own census
     derivation so the two authorities cannot drift apart silently. *)
  List.iter
    (fun (route, _id, _role, path) ->
      assert_equal ~msg:(route ^ " path agrees with the public profile suite")
        (Suite.route_source route) path)
    routes

(* ------------------------------------------------------------------ *)
(* 2. Installed/direct identity for all ten routes. *)

let compile_route (route, _id, _role, path) =
  let route_dir = Filename.concat run_root (sanitize_route route) in
  if not (Sys.file_exists route_dir) then Unix.mkdir route_dir 0o700;
  let output = outputs route_dir in
  let result = run_compile ~source:path output in
  assert_equal ~printer:string_of_int
    ~msg:(route ^ " installed compile: " ^ result.stderr) 0 result.status;
  assert_equal ~msg:(route ^ " stdout") "" result.stdout;
  (if String.equal route "FC00/always-accept" then
     (* Lane 90 r33 (review r30 B4.5): the R1 route warns on every CLI
        path including compile --source (exit 0). *)
     assert_bool
       (route ^ " stderr carries KARD-W001: " ^ result.stderr)
       (let needle = "KARD-W001" in
        let n = String.length needle in
        let rec loop i =
          i + n <= String.length result.stderr
          && (String.sub result.stderr i n = needle || loop (i + 1))
        in
        loop 0)
   else
     assert_equal ~msg:(route ^ " stderr") "" result.stderr);
  Suite.assert_no_publication_residue route_dir;
  (route, { route; source_path = path; source_text = read path;
            pretty = output.pretty; output })

let test_installed_direct_identity _ =
  route_states := List.map snd (List.map compile_route (census_routes ()));
  List.iter
    (fun state ->
      let route = state.route in
      let api =
        Cabol_karda.Surface.compile_located_for_output
          ~path:state.source_path ~output_file:state.pretty state.source_text
      in
      assert_bool (route ^ " direct compile must succeed")
        (not (Cabol_backend.Diagnostic.has_error api.diagnostics));
      let artifacts =
        match api.artifacts with
        | Some arts -> arts
        | None ->
            assert_failure (route ^ " direct compile produced no artifacts")
      in
      let direct_value name = function
        | Some text -> text
        | None -> assert_failure (route ^ " direct artifact missing " ^ name)
      in
      let compact = direct_value "compact" artifacts.uplc_compact_text in
      let source_map = direct_value "map" artifacts.source_map_v3 in
      let installed_pretty = read state.pretty in
      assert_equal ~msg:(route ^ " installed pretty equals direct uplc_text")
        artifacts.uplc_text installed_pretty;
      assert_equal ~msg:(route ^ " installed compact equals direct compact")
        compact (read state.output.compact);
      assert_equal ~msg:(route ^ " installed map equals direct source map")
        source_map (read state.output.source_map);
      assert_equal
        ~msg:(route ^ " installed fingerprint equals direct fingerprint")
        artifacts.build_fingerprint (read state.output.fingerprint);
      (* Blueprint: rebuilt from the same direct artifact inputs. The
         public builder permits the compiledCode comparison — the
         CLI-built blueprint's compiledCode must equal the double-CBOR
         wrap of the flat encoding of the published (== direct) pretty
         text — and must carry the same fingerprint. *)
      let blueprint_fields =
        match Yojson.Safe.from_file state.output.blueprint with
        | `Assoc fields -> fields
        | _ -> assert_failure (route ^ " blueprint root must be an object")
      in
      assert_equal ~msg:(route ^ " blueprint fingerprint")
        (Some (`String (String.trim (read state.output.fingerprint))))
        (List.assoc_opt "buildFingerprint" blueprint_fields);
      let compiled_code =
        match List.assoc_opt "validators" blueprint_fields with
        | Some (`List [ `Assoc validator ]) -> (
            match List.assoc_opt "compiledCode" validator with
            | Some (`String hex) -> hex
            | _ -> assert_failure (route ^ " blueprint compiledCode absent"))
        | _ -> assert_failure (route ^ " blueprint validators shape")
      in
      (match pluc_flat_encode installed_pretty with
      | Error cause ->
          assert_failure (route ^ " pluc flat of published pretty: " ^ cause)
      | Ok flat ->
          assert_equal
            ~msg:(route ^ " compiledCode == wrap(flat(published pretty))")
            (Cabol_common.Cip57.double_cbor_wrap_hex flat) compiled_code);
      (* The installed map validates against the installed pretty text and
         names the actual paths. *)
      Suite.assert_coherent_map ~source:state.source_path
        ~pretty:state.pretty state.output.source_map;
      incr identities)
    !route_states

(* ------------------------------------------------------------------ *)
(* 3. Signatory matrix — ten behaviors, four cases each. *)

type needed =
  | Datum_key of int
  | Signer_key of int
  | Threshold_keys of int * int

let signatory_behaviors =
  [
    ("FC01/claim", "fc01-claim-accept", Datum_key 0);
    ("FC01/port", "fc01-claim-accept", Datum_key 0);
    ("FC01/refund", "fc01-refund-accept", Signer_key 0);
    ("FC02/hello-owner", "fc02-accept", Signer_key 0);
    ("FC03/multisig-threshold", "fc03-accept", Threshold_keys (0, 1));
    ("FC05/vault-claim-cancel", "fc05-claim-accept", Datum_key 0);
    ("FC05/cancel", "fc05-cancel-accept", Datum_key 1);
    ("FC06/claim", "fc06-claim-accept", Datum_key 1);
    ("FC06/refund", "fc06-refund-accept", Datum_key 0);
    ("FC07/gift-simple", "fc07-accept", Datum_key 0);
  ]

let test_signatory_matrix _ =
  List.iter
    (fun (route, case_id, key_spec) ->
      let artifact_route = match route with
        | "FC05/cancel" -> "FC05/vault-claim-cancel"
        | "FC06/claim" | "FC06/refund" -> "FC06/htlc-hashlock"
        | _ -> route in
      let state = state_of artifact_route in
      let base = frozen_case case_id in
      let label what = Printf.sprintf "%s %s [%s]" route case_id what in
      let key_of index =
        signatory_key ~what:(route ^ " signatory") ~index base
      in
      let datum_of index = datum_key ~what:(route ^ " datum") ~index base in
      let needed, prefix =
        match key_spec with
        | Datum_key index -> (datum_of index, None)
        | Signer_key index -> (key_of index, None)
        | Threshold_keys (prefix_index, completing_index) ->
            (* FC03: the completing key must be distinct from the key the
               prefix already satisfies — placement stays load-bearing. *)
            let prefix_key = key_of prefix_index in
            let completing = key_of completing_index in
            if String.equal prefix_key completing then
              assert_failure (route ^ ": threshold keys must be distinct");
            (completing, Some prefix_key)
      in
      (* KRD-10 (Oct 14, c6c060a11): the signatories view enforces
         exactly-28-byte elements — a short element errors the walk
         instead of comparing false. The matrix decoys must therefore
         be KRD-10-valid 28-byte keys (distinct by construction); the
         shared 4-byte unrelated_signer/unrelated_ninth stay for the
         outputs/keys uses whose walks tolerate them. *)
      let filler28 count =
        List.init count (fun i -> String.make 26 'a' ^ Printf.sprintf "%02x" i)
      in
      let ninth28 = String.make 28 'b' in
      let filler count = filler28 count in
      let seven = filler 7 and eight = filler 8 in
      (* Each constructed list carries pairwise-distinct keys (the needed
         key and any threshold prefix key are disjoint from the fillers,
         which are distinct by construction and from the ninth). *)
      distinct_all ([ needed; ninth28 ] @ seven);
      distinct_all ([ needed; ninth28 ] @ eight);
      (match prefix with
      | Some prefix_key ->
          distinct_all ([ prefix_key; needed; ninth28 ] @ seven);
          distinct_all ([ prefix_key; needed; ninth28 ] @ eight)
      | None -> ());
      let case keys expected what =
        assert_equal ~msg:(label (what ^ " cardinality"))
          (if String.starts_with ~prefix:"S=8" what then 8 else 9)
          (List.length keys);
        execute ~label:(label what) ~pretty:state.pretty
          (with_signatories keys base) expected
      in
      (match prefix with
      | Some prefix_key ->
          (* 2-of-3 threshold: the prefix key rides along, the completing
             key is placed by each case. *)
          case (prefix_key :: filler 6 @ [ needed ]) Accept
            "S=8 threshold completes at 8";
          case (prefix_key :: seven) Reject "S=8 threshold never completes";
          case (prefix_key :: seven @ [ needed ]) Accept
            "S+1 threshold completes only at 9";
          case (prefix_key :: needed :: List.tl seven @ [ ninth28 ])
            Accept "S+1 prefix success plus unrelated ninth"
      | None ->
          case (seven @ [ needed ]) Accept "S=8 needed at 8";
          case eight Reject "S=8 needed absent";
          case (eight @ [ needed ]) Accept "S+1 needed only at 9";
          case (needed :: seven @ [ ninth28 ]) Accept
            "S+1 prefix success plus unrelated ninth");
      signatory_count := !signatory_count + 4)
    signatory_behaviors

(* ------------------------------------------------------------------ *)
(* 4. FC05 outputs. *)

let test_fc05_outputs _ =
  let claim = state_of "FC05/vault-claim-cancel" in
  let base = frozen_case "fc05-claim-accept" in
  let label what = Printf.sprintf "FC05 claim outputs [%s]" what in
  let payment = List.nth (outputs_of ~what:"fc05" base) 0 in
  let payment_key = payment_credential ~what:"fc05 frozen payment" payment in
  assert_bool "FC05 payment goes to the datum beneficiary"
    (String.equal payment_key (datum_key ~what:"fc05" ~index:0 base));
  let unrelated_output index =
    with_output_credential ~what:"fc05 unrelated output"
      ~key:(unrelated_signer index) payment
  in
  let zero_payment =
    with_output_lovelace ~what:"fc05 zero payment" ~amount:0 payment
  in
  let case outs expected what =
    execute ~label:(label what) ~pretty:claim.pretty
      (with_outputs outs base) expected
  in
  case (List.init 7 unrelated_output @ [ payment ]) Accept
    "O=8 sufficient payment only at 8";
  case (List.init 7 unrelated_output @ [ zero_payment ]) Reject
    "O=8 insufficient payment";
  case (List.init 7 unrelated_output @ [ zero_payment; payment ]) Accept
    "O+1 sufficient payment only at 9";
  case
    (payment
    :: List.init 7 unrelated_output
    @ [ with_output_credential ~what:"fc05 ninth output" ~key:unrelated_ninth
          payment ])
    Accept "O+1 prefix payment plus unrelated ninth";
  output_count := !output_count + 4;
  (* Cancel arm control: the output bound applies only to the branch that
     walks outputs. A valid custodian signature with nine unrelated
     outputs must still accept. *)
  let cancel_base = frozen_case "fc05-cancel-accept" in
  execute ~label:"FC05 cancel [nine unrelated outputs]" ~pretty:claim.pretty
    (with_outputs (List.init 9 unrelated_output) cancel_base)
    Accept;
  incr cancel_count

(* ------------------------------------------------------------------ *)
(* 5. FC04 inputs and policies. *)

let test_fc04_inputs _ =
  let state = state_of "FC04/nft-mint-one-shot" in
  let base = frozen_case "fc04-accept" in
  let authority = List.nth (inputs_of ~what:"fc04" base) 0 in
  let authority_txid = txin_txid ~what:"fc04 authority" authority in
  assert_bool "FC04 authority input is the source's 32-byte all-ones txid"
    (String.length authority_txid = 32);
  let unrelated_input =
    with_input_txid ~what:"fc04 unrelated input" ~txid:unrelated_txid authority
  in
  let case ins expected what =
    execute ~label:(Printf.sprintf "FC04 inputs [%s]" what) ~pretty:state.pretty
      (with_inputs ins base) expected
  in
  case
    (List.init 63 (fun _ -> unrelated_input) @ [ authority ])
    Accept "I=64 authority last";
  case (List.init 64 (fun _ -> unrelated_input)) Reject "I=64 authority absent";
  case
    (List.init 64 (fun _ -> unrelated_input) @ [ authority ])
    Accept "I+1 authority last";
  case
    (authority :: List.init 64 (fun _ -> unrelated_input))
    Accept "authority first plus over-bound tail";
  input_count := !input_count + 4

let test_fc04_policies _ =
  let state = state_of "FC04/nft-mint-one-shot" in
  let base = frozen_case "fc04-accept" in
  let current = mint_policy_key ~what:"fc04" base in
  let frozen_inner =
    match mint_entries_of ~what:"fc04" base with
    | (U.B policy, inner) :: _ when Bytes.equal policy (Bytes.of_string current)
      -> inner
    | _ -> assert_failure "fc04 frozen mint lacks the current-policy entry"
  in
  let unrelated_entry index =
    mint_entry (unrelated_policy index) frozen_inner
  in
  distinct_all (current :: List.init 65 unrelated_policy);
  let case mint expected what =
    execute ~label:(Printf.sprintf "FC04 policies [%s]" what)
      ~pretty:state.pretty (with_mint mint base) expected
  in
  case
    (mint_of
       (List.init 63 unrelated_entry @ [ mint_entry current frozen_inner ]))
    Accept "P=64 current policy last";
  case (mint_of (List.init 64 unrelated_entry)) Reject
    "P=64 current policy absent";
  case
    (mint_of
       (List.init 64 unrelated_entry @ [ mint_entry current frozen_inner ]))
    Accept "P+1 current policy last";
  case
    (mint_of
       (mint_entry current frozen_inner :: List.init 64 unrelated_entry))
    Accept "current policy first plus over-bound tail";
  policy_count := !policy_count + 4;
  (* Current-policy inner exact-singleton rule retained: a second inner
     asset — even at quantity zero — rejects within the bound. *)
  let two_asset_inner =
    U.Map
      [ (U.B (Bytes.of_string "bb"), U.I (z 1));
        (U.B (Bytes.of_string "cc"), U.I (z 0)) ]
  in
  case (mint_of [ mint_entry current two_asset_inner ]) Reject
    "inner map has a second asset";
  incr policy_inner_count

(* ------------------------------------------------------------------ *)
(* 6. FC00 noninterference. *)

let test_fc00_noninterference _ =
  let state = state_of "FC00/always-accept" in
  let base = frozen_case "fc00-accept" in
  let signers =
    match txinfo_field ~what:"fc00" ~index:P.TxInfo.signatories base with
    | U.DataList items ->
        List.map
          (function
            | U.B bytes -> Bytes.to_string bytes
            | _ -> assert_failure "fc00 signatory is not a bytestring")
          items
    | _ -> assert_failure "fc00 signatories is not a list"
  in
  let outs = outputs_of ~what:"fc00" base in
  let ins = inputs_of ~what:"fc00" base in
  let unrelated_output index =
    with_output_credential ~what:"fc00 unrelated output"
      ~key:(unrelated_signer index) (List.nth outs 0)
  in
  let unrelated_input =
    with_input_txid ~what:"fc00 unrelated input" ~txid:unrelated_txid
      (List.nth ins 0)
  in
  let unrelated_mint_entry index =
    mint_entry (unrelated_policy index) (inner_one "bb" 1)
  in
  execute ~label:"FC00 [9 signatories]" ~pretty:state.pretty
    (with_signatories
       (signers @ List.init (9 - List.length signers) unrelated_signer)
       base)
    Accept;
  execute ~label:"FC00 [9 outputs]" ~pretty:state.pretty
    (with_outputs
       (outs @ List.init (9 - List.length outs) unrelated_output)
       base)
    Accept;
  execute ~label:"FC00 [65 inputs]" ~pretty:state.pretty
    (with_inputs
       (ins @ List.init (65 - List.length ins) (fun _ -> unrelated_input))
       base)
    Accept;
  execute ~label:"FC00 [65 policies]" ~pretty:state.pretty
    (with_mint (mint_of (List.init 65 unrelated_mint_entry)) base)
    Accept;
  noninterference_count := !noninterference_count + 4

(* ------------------------------------------------------------------ *)
(* 7. Purpose matrix and source-purpose coherence. *)

let test_purpose_matrix _ =
  List.iter
    (fun state ->
      let route = state.route in
      let expected = expected_purpose route in
      let base = frozen_case (route_case_id route) in
      execute ~label:(route ^ " [correct purpose]") ~pretty:state.pretty base
        Accept;
      incr purpose_positive_count;
      let (_, _, _, correct_script_info) =
        script_context_fields ~what:(route ^ " script info") base
      in
      let correct_tag =
        match correct_script_info with
        | U.Constr (tag, _) -> Z.to_int tag
        | _ -> assert_failure (route ^ ": script info is not a Constr")
      in
      assert_equal ~printer:string_of_int
        ~msg:(route ^ " context carries the expected purpose tag")
        (purpose_tag expected) correct_tag;
      List.iter
        (fun (wrong, _, _) ->
          if wrong <> expected then begin
            let mutated =
              with_script_info (script_info_of_purpose wrong) base
            in
            let (_, tx_before, redeemer_before, info_before) =
              script_context_fields ~what:route base
            in
            let (_, tx_after, redeemer_after, info_after) =
              script_context_fields ~what:route mutated
            in
            assert_bool (route ^ ": TxInfo preserved")
              (data_equal tx_before tx_after);
            assert_bool (route ^ ": redeemer preserved")
              (data_equal redeemer_before redeemer_after);
            assert_bool (route ^ ": only ScriptInfo changed")
              (not (data_equal info_before info_after));
            execute
              ~label:
                (Printf.sprintf "%s [wrong purpose %s]" route
                   (K.purpose_to_string wrong))
              ~pretty:state.pretty mutated Reject;
            incr purpose_wrong_count
          end)
        E.purpose_shapes)
    !route_states

(* Coherence: checked/inferred source purpose = Backend_input.purpose =
   emitted runtime guard. The inference leg is the successful direct
   compile of the very source (route recognition picks the lowerer, and
   the lowerer declares Backend_input.purpose); the emitted-guard leg is
   the sixty-case matrix above; the textual leg pins the source's own
   purpose declaration. *)
let test_purpose_coherence _ =
  List.iter
    (fun state ->
      let route = state.route in
      match expected_purpose route with
      | K.Spending ->
          if
            String.equal route "FC05/vault-claim-cancel"
            || String.equal route "FC06/htlc-hashlock"
          then
            assert_equal ~msg:(route ^ " declares Spending exactly once") 1
              (occurrence_count ~needle:"s: Spending $ ctx`script"
                 state.source_text)
          else if
            String.equal route "FC07/gift-simple"
            || String.equal route "FC01/refund"
          then
            (* Purpose-combinator form: the applied validator names
               Spending exactly once. *)
            assert_equal
              ~msg:(route ^ " applies the Spending validator exactly once")
              1
              (occurrence_count ~needle:"spendingValidator["
                 state.source_text)
          else
            assert_bool
              (route ^ " headerless Spending route states no purpose header")
              (declaration_count ~keyword:"purpose" state.source_text = 0)
      | K.Minting ->
          (* The array route reads script_info`current_policy; the locked
             route binds the Minting narrow and reads its currencySymbol.
             Either spelling owns the minting projection. *)
          let text = state.source_text in
          let array_spelling =
            occurrence_count ~needle:"script_info`current_policy" text >= 1
          in
          let locked_spelling =
            occurrence_count ~needle:"Minting $ ctx`script" text >= 1
            && occurrence_count ~needle:"currencySymbol" text >= 1
          in
          assert_bool
            (route ^ " owns the minting projection (array or locked spelling)")
            (array_spelling || locked_spelling)
      | _ -> assert_failure (route ^ ": unexpected enrolled purpose"))
    !route_states

(* ------------------------------------------------------------------ *)
(* 8. Source-purpose mutants. *)

let mutant_of route source_text =
  (* Locked module sources declare their purpose with a narrow (or a
     purpose combinator), never a header: the incompatible-purpose mutant
     swaps the declared constructor, exactly one occurrence. Bodies with
     no purpose-dependent operation compile and flip the frozen verdict;
     datum/currency projections refuse under the swapped gate. *)
  let swap ~needle ~replacement =
    assert_equal ~msg:(route ^ " mutant target occurs once") 1
      (occurrence_count ~needle source_text);
    assert_equal ~msg:(route ^ " mutant replacement is absent") 0
      (occurrence_count ~needle:replacement source_text);
    let mutated = replace_once ~needle ~replacement source_text in
    assert_equal ~msg:(route ^ " mutant removes the original token") 0
      (occurrence_count ~needle mutated);
    assert_equal ~msg:(route ^ " mutant inserts the replacement once") 1
      (occurrence_count ~needle:replacement mutated);
    (needle, replacement, mutated)
  in
  if occurrence_count ~needle:"s: Spending $ ctx`script" source_text = 1 then
    swap ~needle:"s: Spending $ ctx`script"
      ~replacement:"s: Minting $ ctx`script"
  else if
    occurrence_count ~needle:"m: Minting $ ctx`script" source_text = 1
  then
    swap ~needle:"m: Minting $ ctx`script"
      ~replacement:"m: Spending $ ctx`script"
  else if occurrence_count ~needle:"spendingValidator" source_text = 1 then
    swap ~needle:"spendingValidator" ~replacement:"mintingValidator"
  else
    (* Headerless routes: the smallest incompatible explicit-purpose header
       Karda's existing grammar accepts. FC04 is Minting, so its incompatible
       header declares Spending; the nine Spending routes declare Minting. *)
    let token =
      if String.equal route "FC04/nft-mint-one-shot" then
        "purpose: spending"
      else "purpose: minting"
    in
    assert_equal ~msg:(route ^ " incompatible header is absent") 0
      (occurrence_count ~needle:token source_text);
    let header =
      if String.equal route "FC04/nft-mint-one-shot" then
        "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n\n"
      else "plutus: v3\npurpose: minting\nredeemer: _\n\n"
    in
    let mutated = header ^ source_text in
    assert_equal ~msg:(route ^ " incompatible header occurs once") 1
      (occurrence_count ~needle:token mutated);
    (token, "", mutated)

let test_source_purpose_mutants _ =
  with_temp_dir "rb01-mutants" (fun root ->
      List.iter
        (fun (route, _id, _role, path) ->
          let original = read path in
          let (token, replacement, mutated) = mutant_of route original in
          if replacement = "" then
            (* Additive header: the original source survives intact beneath
               the header, and the purpose token appears exactly once. *)
            assert_bool (route ^ ": original body intact after header")
              (Suite.contains ~needle:original mutated)
          else
            assert_bool (route ^ ": one-token replacement only")
              (String.length mutated
               = String.length original + String.length replacement
                 - String.length token);
          let case_dir = Filename.concat root (sanitize_route route) in
          if not (Sys.file_exists case_dir) then Unix.mkdir case_dir 0o700;
          let mutant_path = Filename.concat case_dir "mutant.karda" in
          write mutant_path mutated;
          let output = outputs case_dir in
          let result = run_compile ~source:mutant_path output in
          if result.status = 2 then begin
            (* Located structured diagnostic, no artifact, no publication. *)
            assert_equal ~msg:(route ^ " mutant diagnostic stdout") ""
              result.stdout;
            assert_bool (route ^ " mutant diagnostic is one LF-terminated line")
              (String.ends_with ~suffix:"\n" result.stderr
               && List.length (String.split_on_char '\n' result.stderr) = 2);
            (match Yojson.Safe.from_string result.stderr with
            | `Assoc fields ->
                assert_equal ~msg:(route ^ " mutant diagnostic keys")
                  [ "code"; "schema"; "span" ]
                  (List.map fst fields |> List.sort String.compare);
                assert_equal (Some (`String "cabol.family.diagnostic/v1"))
                  (List.assoc_opt "schema" fields);
                (* E2826 refuses a purpose-dependent projection under the
                   swapped gate: the datum key is unknown to the declared
                   Minting record, the currency key unknown to the Spending
                   gate. Mutants whose bodies have no such projection
                   compile and flip the frozen verdict instead (no table
                   entry: FC00, FC02, FC03, FC01/refund, FC07). E2512
                   remains the array header-mutant code. *)
                let code, line, first, last, operation = match route with
                  | "FC04/nft-mint-one-shot" ->
                      ("KARD-E2826", 17, 43, 58, "`currencySymbol")
                  | "FC05/vault-claim-cancel" ->
                      ("KARD-E2826", 19, 14, 20, "`datum")
                  | "FC06/htlc-hashlock" ->
                      ("KARD-E2826", 19, 14, 20, "`datum")
                  | "FC01/claim" ->
                      ("KARD-E2826", 26, 14, 20, "`datum")
                  | "FC01/port" ->
                      ("KARD-E2826", 21, 14, 20, "`datum")
                  | _ -> ("KARD-E2512", 3, 11, 12, "_")
                in
                assert_equal ~msg:(route ^ " purpose diagnostic code")
                  (Some (`String code)) (List.assoc_opt "code" fields);
                assert_equal ~msg:(route ^ " incompatible operation span")
                  (Some (`Assoc ["line_start", `Int line;
                    "column_start", `Int first; "line_end", `Int line;
                    "column_end", `Int last]))
                  (List.assoc_opt "span" fields);
                let text = List.nth (String.split_on_char '\n' mutated) (line - 1) in
                if operation <> "" then
                  assert_equal ~msg:(route ^ " diagnostic selects the purpose-dependent operation")
                    operation (String.sub text (first - 1) (last - first))
                else
                  assert_bool "Spending invalidates FC04 authority input operation"
                    (Suite.contains ~needle:"authority_once" text)
            | _ -> assert_failure (route ^ " mutant diagnostic must be JSON"));
            Suite.assert_no_artifacts output;
            Suite.assert_no_publication_residue case_dir;
            incr mutant_diagnosed_count
          end
          else if result.status = 0 then begin
            (* A compiled mutant must be run; artifact difference alone is
               insufficient. The mutated purpose no longer matches the
               original route's purpose, so the original frozen accept
               context must now reject in the mutant's retained UPLC. *)
            Suite.assert_coherent_outputs ~source:mutant_path output;
            execute
              ~label:(route ^ " compiled mutant [original purpose context]")
              ~pretty:output.pretty
              (frozen_case (route_case_id route)) Reject;
            incr mutant_compiled_count
          end
          else
            assert_failure
              (Printf.sprintf
                 "%s source-purpose mutant: unexpected CLI status %d: %s"
                 route result.status result.stderr))
        (census_routes ());
      assert_equal ~msg:"exactly ten source-purpose mutants" 10
        (!mutant_diagnosed_count + !mutant_compiled_count))

(* ------------------------------------------------------------------ *)
(* 9. Mutation-helper no-op control. *)

let test_mutation_helpers_refuse_noops _ =
  let base = frozen_case "fc05-claim-accept" in
  let expect_refusal label f =
    match f () with
    | () -> assert_failure (label ^ ": no-op mutation must fail")
    | exception (OUnitTest.OUnit_failure message) ->
        assert_bool (label ^ ": exact no-op refusal")
          (Suite.contains ~needle:"no-op mutation — replacement equals the original field" message)
  in
  let signers =
    match txinfo_field ~what:"noop" ~index:P.TxInfo.signatories base with
    | U.DataList items ->
        List.map
          (function
            | U.B bytes -> Bytes.to_string bytes
            | _ -> assert_failure "signatory is not a bytestring")
          items
    | _ -> assert_failure "signatories is not a list"
  in
  let (_, _, _, script_info) = script_context_fields ~what:"noop" base in
  expect_refusal "signatories no-op" (fun () ->
      ignore (with_signatories signers base));
  expect_refusal "outputs no-op" (fun () ->
      ignore (with_outputs (outputs_of ~what:"noop" base) base));
  expect_refusal "inputs no-op" (fun () ->
      ignore (with_inputs (inputs_of ~what:"noop" base) base));
  expect_refusal "mint no-op" (fun () ->
      ignore (with_mint (txinfo_field ~what:"noop" ~index:P.TxInfo.mint base) base));
  expect_refusal "script_info no-op" (fun () ->
      ignore (with_script_info script_info base));
  (* A no-op with an equal-but-rebuilt list (same data, new allocation)
     must fail the same way: the helper compares structure, not identity. *)
  expect_refusal "signatories rebuilt no-op" (fun () ->
      ignore (with_signatories (List.map (fun s -> s) signers) base))

(* ------------------------------------------------------------------ *)
(* 10. Counters. *)

let test_counters _ =
  let bound_walks =
    !signatory_count + !output_count + !input_count + !policy_count
  in
  assert_equal ~msg:"installed/direct route identities" 10 !identities;
  assert_equal ~msg:"signatory assertions (10 behaviors x 4)" 40
    !signatory_count;
  assert_equal ~msg:"FC05 Claim output assertions" 4 !output_count;
  assert_equal ~msg:"FC05 Cancel unread-output control" 1 !cancel_count;
  assert_equal ~msg:"FC04 authority-input assertions" 4 !input_count;
  assert_equal ~msg:"FC04 outer-policy assertions" 4 !policy_count;
  assert_equal ~msg:"FC04 inner-map semantic negative" 1
    !policy_inner_count;
  assert_equal ~msg:"FC00 noninterference controls" 4 !noninterference_count;
  assert_equal ~msg:"correct-purpose positives" 10 !purpose_positive_count;
  assert_equal ~msg:"wrong-purpose executions (10 routes x 5)" 50
    !purpose_wrong_count;
  assert_equal ~msg:"source-purpose mutants" 10
    (!mutant_diagnosed_count + !mutant_compiled_count);
  assert_bool "dynamic bound-walk assertions exceed the approved minimum 40"
    (bound_walks > 40);
  assert_equal ~msg:"bound-walk matrix supplies 52 assertions" 52 bound_walks;
  Printf.printf
    "RB-01 counters: installed_direct_identities=%d signatory=%d output=%d \
     input=%d policy=%d policy_inner=%d noninterference=%d \
     purpose_positive=%d purpose_wrong=%d mutants_diagnosed=%d \
     mutants_compiled=%d bound_walks=%d\n"
    !identities !signatory_count !output_count !input_count !policy_count
    !policy_inner_count !noninterference_count !purpose_positive_count
    !purpose_wrong_count !mutant_diagnosed_count !mutant_compiled_count
    bound_walks

let suite =
  "karda-enrolled-bounds-purpose"
  >::: [
         "installed bounds profile is S8 O8 I64 P64"
         >:: test_installed_bounds_profile;
         "census selects exactly the audited ten sources"
         >:: test_census_oracle;
         "ten installed/direct route identities"
         >:: test_installed_direct_identity;
         "signatory bound matrix (40)" >:: test_signatory_matrix;
         "FC05 output bound matrix (4 + Cancel control)" >:: test_fc05_outputs;
         "FC04 authority-input bound matrix (4)" >:: test_fc04_inputs;
         "FC04 outer-policy bound matrix (4 + inner negative)"
         >:: test_fc04_policies;
         "FC00 noninterference controls (4)" >:: test_fc00_noninterference;
         "purpose matrix (10 positives + 50 wrong)" >:: test_purpose_matrix;
         "source purpose coherence" >:: test_purpose_coherence;
         "source-purpose mutants (10)" >:: test_source_purpose_mutants;
         "mutation helpers refuse no-ops" >:: test_mutation_helpers_refuse_noops;
         "counters exceed the approved minimums" >:: test_counters;
       ]

let () =
  (* Shared route artifacts and counters make this suite order-dependent;
     force the sequential runner even under a bare `dune exec`, where the
     dune stanza's OUNIT_RUNNER environment is absent. *)
  (match Sys.getenv_opt "OUNIT_RUNNER" with
  | Some _ -> ()
  | None -> Unix.putenv "OUNIT_RUNNER" "sequential");
  run_test_tt_main suite
