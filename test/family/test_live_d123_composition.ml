(** Live D1→D2→D3 composition from installed frontends.

    The eighty-route census inventory remains a hard gate. The forty-profile
    live publish/R5 walk is a RED aggregator: it attempts every enrolled
    route, records every real mismatch, and fails closed without changing
    frozen expected outcomes. Mutants and the one-route Karda FC00 path that
    already compose stay. *)

open OUnit2

module Evidence = Cabol_family_evidence
module Runner = L4_public_route_runner
module D1 = Cabol_family_driver.Driver_d1
module D2 = Cabol_family_driver.Driver_d2
module D3 = Cabol_family_driver.Driver_d3
module R2 = Evidence.Artifact_receipt_r2
module R3 = Evidence.Retained_vector_r3
module R4 = Evidence.Cost_serialization_r4
module D3_input = Evidence.Publication_input_d3
module R5 = Evidence.Reproducibility_r5
module Seam = Live_d123_composition_seam
module Frozen = Family_frozen_data

let rec find_repo_root directory =
  let marker =
    Filename.concat directory "test/family/family_contract_coverage.json"
  in
  if Sys.file_exists marker then Unix.realpath directory
  else
    let parent = Filename.dirname directory in
    if String.equal parent directory then
      assert_failure "cannot locate repository root"
    else find_repo_root parent

let repo_root = find_repo_root (Sys.getcwd ())

let coverage_path =
  Filename.concat repo_root "test/family/family_contract_coverage.json"

let frozen_path =
  Filename.concat repo_root "test/family/frozen_semantic_cases.json"

let install_bin = Filename.concat repo_root "_build/install/default/bin"

let evidence_roots_path =
  Filename.concat repo_root "test/family/d123_live_roots.json"

let candidate_tree_receipt_path =
  Filename.concat repo_root "test/family/d123_candidate_install.json"

(** Isolated closure is this candidate: git archive of the staged write-tree,
    then dune build @install. Never sibling ignored _build trees. *)

type isolated_closure = {
  root : string;
  bin : string;
  commit : string;
  tree : string;
  executable_sha256 : (string * string) list;
}

let ensure_isolated_closure_ref : (unit -> isolated_closure) ref =
  ref (fun () -> assert_failure "isolated closure is not ready")

let ensure_isolated_closure () = !ensure_isolated_closure_ref ()

let karda_fc00_profile_text =
  Evidence.Family_production_registry.route_profile_id ~language_id:"karda"
    ~cell_id:"fc00" ~variant:"always-accept"

let pascard_fc00_profile_text =
  Evidence.Family_production_registry.route_profile_id ~language_id:"pascard"
    ~cell_id:"fc00" ~variant:"always-accept"

let profile_of text =
  match Evidence.Route_profile_id.of_string text with
  | Some value -> value
  | None -> assert_failure ("invalid profile id " ^ text)

let karda_fc00_profile = profile_of karda_fc00_profile_text
let pascard_fc00_profile = profile_of pascard_fc00_profile_text

let write ?(mode = 0o600) path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents);
  Unix.chmod path mode

let write_json path json =
  write path (Yojson.Safe.pretty_to_string json ^ "\n")

let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      Array.to_list (Sys.readdir path)
      |> List.iter (fun name -> remove_tree (Filename.concat path name));
      Unix.rmdir path
  | _ -> Unix.unlink path

let with_temp action =
  let marker = Filename.temp_file "cabol-live-d123-" ".tmp" in
  Sys.remove marker;
  Unix.mkdir marker 0o700;
  let preserve () =
    Printf.eprintf "D123 retained workspace: %s\n%!" (Unix.realpath marker) in
  match action (Unix.realpath marker) with
  | result ->
      if Sys.getenv_opt "CABOL_D123_KEEP_OUTPUTS" = Some "1" then preserve ()
      else if Sys.file_exists marker then remove_tree marker;
      result
  | exception error -> preserve (); raise error

let get_ok_runner = function
  | Ok value -> value
  | Error error ->
      assert_failure
        (Runner.error_code error ^ " at " ^ Runner.error_location error ^ ": "
       ^ Runner.error_message error)

let get_ok_d1 = function
  | Ok value -> value
  | Error error ->
      assert_failure (D1.error_code error ^ ": " ^ D1.error_message error)

let get_ok_d2 = function
  | Ok value -> value
  | Error error ->
      assert_failure (D2.error_code error ^ ": " ^ D2.error_message error)

let get_ok_seam = function
  | Ok value -> value
  | Error error ->
      assert_failure
        (Seam.error_code error ^ " at " ^ Seam.error_location error ^ ": "
       ^ Seam.error_message error)

let with_bin_path bin action =
  List.iter
    (fun name ->
      assert_bool ("installed " ^ name ^ " is present")
        (Sys.file_exists (Filename.concat bin name)))
    [ "pascard"; "adabasic"; "karda"; "cardalog" ];
  let prior = Option.value ~default:"" (Sys.getenv_opt "PATH") in
  Unix.putenv "PATH" (bin ^ ":" ^ prior);
  Fun.protect ~finally:(fun () -> Unix.putenv "PATH" prior) action

let with_install_path action = with_bin_path install_bin action

let with_production_install_path action =
  let closure = ensure_isolated_closure () in
  with_bin_path closure.bin action

type executable_binding = {
  name : string;
  sha256 : string;
  source_tree : string;
}

let executable_closure_of_install ~bin ~source_tree name =
  let path = Filename.concat bin name in
  if not (Sys.file_exists path) then Error ("missing " ^ name)
  else
    let real = try Unix.realpath path with Unix.Unix_error _ -> path in
    let bytes =
      In_channel.with_open_bin real (fun channel ->
          Bytes.of_string (In_channel.input_all channel))
    in
    Ok
      { name;
        sha256 = Cabol_common.Sha256.hex_bytes bytes;
        source_tree }

let protocol_fake_script =
  {|#!/bin/sh
set -eu
out=""; compact=""; map=""; fingerprint=""; blueprint=""; source=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --out) out=$2; shift 2 ;;
    --compact-out) compact=$2; shift 2 ;;
    --map) map=$2; shift 2 ;;
    --fingerprint) fingerprint=$2; shift 2 ;;
    --blueprint) blueprint=$2; shift 2 ;;
    --source) source=$2; shift 2 ;;
    *) shift ;;
  esac
done
case "$source" in
  *invalid*)
    line=$(wc -l <"$source")
    printf '%s\n' "{\"schema\":\"cabol.family.diagnostic/v1\",\"code\":\"KARD-E2800\",\"span\":{\"line_start\":$line,\"column_start\":1,\"line_end\":$line,\"column_end\":1}}" >&2
    exit 2
    ;;
  *)
    printf '%s\n' '(program 1.1.0 (con unit ()))' >"$out"
    printf '%s\n' '(program 1.1.0 (con unit ()))' >"$compact"
    printf '%s\n' '{"version":3,"file":"out.uplc","sources":["src"],"mappings":"AAAA"}' >"$map"
    printf '%s\n' 'fingerprint-live-red' >"$fingerprint"
    printf '%s\n' '{"validators":[{"compiledCode":"0001"}],"buildFingerprint":"fingerprint-live-red"}' >"$blueprint"
    exit 0
    ;;
esac
|}

let with_protocol_fake_path root action =
  let bin = Filename.concat root "bin" in
  Unix.mkdir bin 0o700;
  List.iter
    (fun name -> write ~mode:0o700 (Filename.concat bin name) protocol_fake_script)
    [ "pascard"; "adabasic"; "karda"; "cardalog" ];
  let prior = Option.value ~default:"" (Sys.getenv_opt "PATH") in
  Unix.putenv "PATH" (bin ^ ":" ^ prior);
  Fun.protect ~finally:(fun () -> Unix.putenv "PATH" prior) action

let frozen_cases =
  let loaded = Frozen.load frozen_path in
  let table = Hashtbl.create 131 in
  List.iter
    (fun (case : Frozen.frozen_case) -> Hashtbl.add table case.id case)
    (loaded.semantic_cases @ loaded.abi_cases);
  table

let pretty_bytes snapshot =
  let observations = D2.Snapshot.observations snapshot in
  let positive =
    List.find
      (fun observation ->
        D1.Entry.case_class (D2.Snapshot.Observation.entry observation)
        = `Positive)
      observations
  in
  let outputs = D2.Snapshot.Observation.outputs positive in
  let rec find index =
    if index = Array.length outputs then None
    else
      let output = outputs.(index) in
      if D2.Snapshot.Output.kind output = D1.Uplc then
        D2.Snapshot.Output.bytes output
      else find (index + 1)
  in
  find 0

let retained_observations ?directory ~snapshot ~profile () =
  let ids =
    match Seam.required_vector_ids profile with
    | Some ids -> ids
    | None -> assert_failure "route has no census-required vectors"
  in
  match pretty_bytes snapshot with
  | None ->
      Error
        { Seam.code = "missing-artifact";
          location = "out.uplc";
          message = "pretty UPLC bytes are absent" }
  | Some uplc_bytes ->
      let pluc, version = Seam.resolve_pluc () |> get_ok_seam in
      Ok
        (List.map
           (fun id ->
             let case =
               match Hashtbl.find_opt frozen_cases id with
               | Some value -> value
               | None -> assert_failure ("frozen vector missing: " ^ id)
             in
             let actual =
               Seam.observe_vector ~pluc ~uplc_bytes
                 ?retain_directory:(Option.map (fun root -> Filename.concat root id) directory)
                 ~argument:case.Frozen.pluc_argument_bytes
                 ()
               |> get_ok_seam
             in
             let input_bytes = Bytes.of_string case.Frozen.input_json_bytes in
             let context_bytes =
               Bytes.of_string case.Frozen.pluc_argument_bytes
             in
             ({ Seam.vector_id = id;
                input_bytes;
                context_bytes;
                expected_input_sha256 = case.Frozen.input_sha256;
                expected_context_bytes =
                  Bytes.of_string case.Frozen.pluc_argument_bytes;
                actual;
                tool_name = "pluc";
                tool_version = Some version }
               : Seam.retained_observation))
           ids
        |> Array.of_list)

let loaded_census () = Runner.load_file ~repo_root coverage_path |> get_ok_runner

let loaded_canonical_census () =
  let closure = ensure_isolated_closure () in
  Runner.load_file ~repo_root:closure.root
    (Filename.concat closure.root "test/family/family_contract_coverage.json")
  |> get_ok_runner

let profile_of_route route =
  profile_of (Runner.Route.route_profile_id route)

let language_of_profile profile =
  match
    String.split_on_char '.' (Evidence.Route_profile_id.to_string profile)
  with
  | language :: _ -> language
  | [] -> assert_failure "empty profile id"

let installed_executable ?(bin = install_bin) profile =
  Filename.concat bin (language_of_profile profile)

let leaf_of profile prefix =
  prefix ^ "-"
  ^ (Evidence.Route_profile_id.to_string profile
    |> String.map (function '.' -> '-' | character -> character))

let stage_and_prepare ~workspace loaded profile =
  Unix.mkdir workspace 0o700;
  let staged =
    Runner.stage_route ~workspace loaded
      (Evidence.Route_profile_id.to_string profile)
    |> get_ok_runner
  in
  D1.prepare ~manifest_path:(Runner.Staged.manifest_path staged)
    ~artifact_parent:(Runner.Staged.artifact_parent staged)
  |> get_ok_d1

let execute_and_snapshot ?(jobs = 1) plan =
  let run = D2.execute ~jobs plan |> get_ok_d2 in
  let snapshot = D2.Run.snapshot run |> get_ok_d2 in
  (run, snapshot)

(* Capture exact child observations before D2/D3 releases its owned files.
   This is diagnostic evidence only; composition continues to use the snapshot. *)
let retain_snapshot ~workspace snapshot =
  let observations = D2.Snapshot.observations snapshot in
  let nonce = match observations with
    | first :: _ -> D2.Snapshot.Observation.entry first |> D1.Entry.artifact_directory
                    |> Filename.dirname |> Filename.basename
    | [] -> assert_failure "empty snapshot" in
  let directory = workspace ^ "-observations-" ^ nonce in
  Unix.mkdir directory 0o700;
  List.iteri (fun index observation ->
      let entry = D2.Snapshot.Observation.entry observation in
      let route = Filename.concat directory (string_of_int index) in
      Unix.mkdir route 0o700;
      write (Filename.concat route "stdout")
        (Bytes.to_string (D2.Snapshot.Observation.stdout observation));
      write (Filename.concat route "stderr")
        (Bytes.to_string (D2.Snapshot.Observation.stderr observation));
      let output_rows =
        D2.Snapshot.Observation.outputs observation |> Array.to_list
        |> List.mapi (fun ordinal output ->
            let leaf = "output-" ^ string_of_int ordinal in
            Option.iter (fun bytes -> write (Filename.concat route leaf) (Bytes.to_string bytes))
              (D2.Snapshot.Output.bytes output);
            `Assoc [ "path", `String (D2.Snapshot.Output.path output);
                     "retained_file", (match D2.Snapshot.Output.bytes output with
                       | None -> `Null | Some _ -> `String leaf) ]) in
      write_json (Filename.concat route "observation.json")
        (`Assoc [ "route", `String (D1.Entry.route_id entry);
                  "cwd", `String (D1.Entry.cwd entry);
                  "argv", `List (Array.to_list (D1.Entry.argv entry) |> List.map (fun s -> `String s));
                  "status", `String (match D2.Snapshot.Observation.status observation with
                    | D2.Exited code -> "exit:" ^ string_of_int code
                    | D2.Signaled signal -> "signal:" ^ string_of_int signal);
                  "outputs", `List output_rows ]))
    (D2.Snapshot.observations snapshot);
  directory

let publish_one ?on_published ?(jobs = 1) ?(mutant = Seam.No_mutant) ?(bin = install_bin)
    ~generation_label ~workspace loaded profile destination_parent
    destination_leaf =
  let plan = stage_and_prepare ~workspace loaded profile in
  assert_equal 2 (List.length (D1.Plan.entries plan));
  let compiler_before = match on_published with
    | None -> None
    | Some _ -> Seam.executable_sha256 (installed_executable ~bin profile) in
  let run, snapshot = execute_and_snapshot ~jobs plan in
  let observations_directory = retain_snapshot ~workspace snapshot in
  assert_equal ~msg:"two snapshot observations" 2
    (List.length (D2.Snapshot.observations snapshot));
  match retained_observations ~directory:observations_directory ~snapshot ~profile () with
  | Error error ->
      ignore (D2.Run.release run);
      Error error
  | Ok observations ->
  match
    Seam.compose_route ~mutant ~generation_label ~snapshot
      ~route_profile_id:profile
      ~expected_executable:(installed_executable ~bin profile)
      ~retained_observations:observations ()
  with
  | Error error ->
      ignore (D2.Run.release run);
      Error error
  | Ok bundle ->
      let map = D3_input.Accepted.artifact_receipt bundle.publication_input
        |> R2.Accepted.source_map |> R2.File_fact.bytes |> Bytes.to_string
        |> Yojson.Safe.from_string in
      assert_equal ~msg:"map.file preserves the exact accepted output argv token"
        ~printer:Yojson.Safe.to_string (`String "out.uplc")
        (Yojson.Safe.Util.member "file" map);
      (match
         Seam.publish_bundle ~destination_parent ~destination_leaf ~bundle ~run
       with
      | Error error ->
          ignore (D2.Run.release run);
          Error error
      | Ok publication ->
          (match
             D3.validate_against ~evidence:bundle.publication_input
               ~directory:(D3.Publication.directory publication)
           with
          | Ok _ ->
              Option.iter (fun callback ->
                  let execution = Qualification_execution.seal_generation
                      ~member:bundle.publication_input ~publication ~snapshot
                      ~directory:observations_directory
                      ~compiler_path:(installed_executable ~bin profile)
                      ~compiler_before:(Option.get compiler_before) ~jobs in
                  match execution with
                  | Ok execution -> callback execution
                  | Error reason -> assert_failure reason) on_published;
              Ok (bundle, publication, observations)
          | Error error ->
              Error
                { Seam.code = D3.error_code error;
                  location = D3.error_location error;
                  message = D3.error_message error
                }))

let publish_one_ok ?on_published ?jobs ?mutant ?bin ~generation_label ~workspace loaded
    profile destination_parent destination_leaf =
  match
    publish_one ?on_published ?jobs ?mutant ?bin ~generation_label ~workspace loaded profile
      destination_parent destination_leaf
  with
  | Ok value -> value
  | Error error ->
      assert_failure
        (Seam.error_code error ^ " at " ^ Seam.error_location error ^ ": "
       ^ Seam.error_message error)

let vector_count bundle =
  Evidence.Publication_input_d3.Accepted.retained_vectors
    bundle.Seam.publication_input
  |> R3.Complete_set.vectors
  |> Array.length

let assert_unique_ids observations =
  let seen = Hashtbl.create (Array.length observations) in
  Array.iter
    (fun (observation : Seam.retained_observation) ->
      if Hashtbl.mem seen observation.vector_id then
        assert_failure ("duplicate vector id " ^ observation.vector_id);
      Hashtbl.add seen observation.vector_id ())
    observations;
  Hashtbl.length seen

let test_inventory_still_stages_eighty_cases _ =
  with_temp @@ fun root ->
  with_install_path @@ fun () ->
  let workspace = Filename.concat root "inventory" in
  Unix.mkdir workspace 0o700;
  let loaded = loaded_census () in
  assert_equal 40 (List.length (Runner.routes loaded));
  let staged = Runner.stage_generation ~workspace loaded |> get_ok_runner in
  let plan =
    D1.prepare ~manifest_path:(Runner.Staged.manifest_path staged)
      ~artifact_parent:(Runner.Staged.artifact_parent staged)
    |> get_ok_d1
  in
  assert_equal ~msg:"eighty-route D1 inventory" 80
    (List.length (D1.Plan.entries plan));
  let profiles =
    D1.Plan.entries plan
    |> List.map (fun entry ->
           Evidence.Route_profile_id.to_string (D1.Entry.route_profile_id entry))
    |> List.sort_uniq String.compare
  in
  assert_equal 40 (List.length profiles);
  ignore (D1.Plan.release_unstarted plan)

let test_route_plans_cover_census_exactly_once _ =
  with_temp @@ fun root ->
  with_install_path @@ fun () ->
  let loaded = loaded_census () in
  let census_ids =
    Runner.routes loaded
    |> List.map Runner.Route.route_profile_id
    |> List.sort String.compare
  in
  assert_equal 40 (List.length census_ids);
  let covered = ref [] in
  List.iteri
    (fun index route ->
      let workspace =
        Filename.concat root (Printf.sprintf "route-%02d" index)
      in
      let profile = profile_of_route route in
      let plan = stage_and_prepare ~workspace loaded profile in
      let entries = D1.Plan.entries plan in
      assert_equal 2 (List.length entries);
      List.iter
        (fun entry ->
          assert_equal
            (Runner.Route.route_profile_id route)
            (Evidence.Route_profile_id.to_string
               (D1.Entry.route_profile_id entry)))
        entries;
      covered := Runner.Route.route_profile_id route :: !covered;
      ignore (D1.Plan.release_unstarted plan))
    (Runner.routes loaded);
  assert_equal census_ids (List.sort String.compare !covered)

let reset_workspace workspace =
  if Sys.file_exists workspace then remove_tree workspace

let option_text printer = function
  | None -> "none"
  | Some value -> printer value

let ser_state = function
  | R4.Observed -> "observed"
  | R4.Serialization_unavailable -> "unavailable"

let cost_state = function
  | R4.Measured -> "measured"
  | R4.Uncosted -> "uncosted"
  | R4.Cost_unavailable -> "unavailable"

let dump_serialization role value =
  Printf.sprintf
    "%s state=%s len=%s sha=%s reason=%s tool=%s version=%s"
    role (ser_state (R4.Serialization.state value))
    (option_text string_of_int (R4.Serialization.length value))
    (option_text Evidence.Sha256_hex.to_string (R4.Serialization.sha256 value))
    (option_text R4.Reason.to_string (R4.Serialization.reason value))
    (R3.Tool_name.to_string (R4.Tool.name (R4.Serialization.tool value)))
    (option_text R3.Tool_version.to_string
       (R4.Tool.version (R4.Serialization.tool value)))

let dump_cost value =
  Printf.sprintf
    "cost state=%s cpu=%s mem=%s era=%s model=%s reason=%s tool=%s version=%s"
    (cost_state (R4.Cost.state value))
    (option_text R4.Natural.to_string (R4.Cost.cpu value))
    (option_text R4.Natural.to_string (R4.Cost.memory value))
    (option_text R4.Ledger_era.to_string (R4.Cost.ledger_era value))
    (option_text Evidence.Sha256_hex.to_string (R4.Cost.cost_model_sha256 value))
    (option_text R4.Reason.to_string (R4.Cost.reason value))
    (R3.Tool_name.to_string (R4.Tool.name (R4.Cost.tool value)))
    (option_text R3.Tool_version.to_string (R4.Tool.version (R4.Cost.tool value)))

let r2_diff first second =
  let left = D3_input.Accepted.artifact_receipt first.Seam.publication_input in
  let right = D3_input.Accepted.artifact_receipt second.Seam.publication_input in
  let pairs = [
    "source", R2.Accepted.source left, R2.Accepted.source right;
    "invalid", R2.Invalid_source.file (R2.Accepted.invalid_source left),
      R2.Invalid_source.file (R2.Accepted.invalid_source right);
    "pretty", R2.Accepted.pretty_uplc left, R2.Accepted.pretty_uplc right;
    "compact", R2.Accepted.compact_uplc left, R2.Accepted.compact_uplc right;
    "map", R2.Accepted.source_map left, R2.Accepted.source_map right;
    "fingerprint", R2.Accepted.fingerprint left, R2.Accepted.fingerprint right;
  ] in
  List.filter_map (fun (label,a,b) ->
    let aa = R2.File_fact.bytes a and bb = R2.File_fact.bytes b in
    if R2.File_fact.path a = R2.File_fact.path b && Bytes.equal aa bb then None
    else
      let rec first_difference i =
        if i >= min (Bytes.length aa) (Bytes.length bb) || Bytes.get aa i <> Bytes.get bb i
        then i else first_difference (i+1) in
      let offset = first_difference 0 in
      let excerpt bytes =
        let start = max 0 (offset-30) in
        Bytes.sub_string bytes start (min 100 (Bytes.length bytes-start)) in
      Some (Printf.sprintf "R2 %s: paths A=%s B=%s lengths A=%d B=%d first-difference=%d A=%S B=%S"
        label (R2.File_fact.path a) (R2.File_fact.path b)
        (Bytes.length aa) (Bytes.length bb) offset (excerpt aa) (excerpt bb))) pairs

let r4_diff first second =
  let left = D3_input.Accepted.r4_facts first.Seam.publication_input in
  let right = D3_input.Accepted.r4_facts second.Seam.publication_input in
  let lines = ref [] in
  let add line = lines := line :: !lines in
  if Array.length left <> Array.length right then
    add
      (Printf.sprintf "cardinality A=%d B=%d" (Array.length left)
         (Array.length right))
  else
    Array.iteri
      (fun index fact_a ->
        let fact_b = right.(index) in
        let id_a =
          R3.Vector_id.to_string (R3.Vector.id (R4.Accepted.vector fact_a))
        and id_b =
          R3.Vector_id.to_string (R3.Vector.id (R4.Accepted.vector fact_b))
        in
        if not (String.equal id_a id_b) then
          add (Printf.sprintf "[%d] id A=%s B=%s" index id_a id_b);
        let dump_side prefix fact =
          [ prefix ^ " " ^ dump_cost (R4.Accepted.cost fact);
            prefix ^ " "
            ^ dump_serialization "raw-flat" (R4.Accepted.raw_flat fact);
            prefix ^ " "
            ^ dump_serialization "validated-flat"
                (R4.Accepted.validated_flat fact);
            prefix ^ " "
            ^ dump_serialization "double-cbor" (R4.Accepted.double_cbor fact)
          ]
        in
        let a_lines = dump_side "" fact_a and b_lines = dump_side "" fact_b in
        List.iter2
          (fun left_line right_line ->
            if not (String.equal left_line right_line) then (
              add (id_a ^ " A" ^ left_line);
              add (id_a ^ " B" ^ right_line)))
          a_lines b_lines)
      left;
  List.rev !lines

let run_all_forty_profiles_two_generations _ =
  with_temp @@ fun root ->
  with_production_install_path @@ fun () ->
  let loaded = loaded_canonical_census () in
  let routes = Runner.routes loaded in
  let closure = ensure_isolated_closure () in
  let producer = Qualification_producer.from_environment ~repo_root
      ~closure_root:(Unix.realpath closure.root) ~commit:closure.commit ~tree:closure.tree
      ~executables:closure.executable_sha256 ~census:loaded in
  Fun.protect ~finally:(fun () -> Option.iter Qualification_producer.abort producer) @@ fun () ->
  assert_equal ~msg:"forty enrolled profiles" 40 (List.length routes);
  let destination_parent = Filename.concat root "published" in
  Unix.mkdir destination_parent 0o700;
  let workspace = Filename.concat root "generation" in
  let gen_a_vectors = ref 0 in
  let gen_b_vectors = ref 0 in
  let gen_a_cases = ref 0 in
  let gen_b_cases = ref 0 in
  let attempted = ref 0 in
  let mismatches = ref [] in
  let root_rows = ref [] in
  let record profile generation code location message =
    mismatches :=
      (profile, generation, code, location, message) :: !mismatches
  in
  List.iter
    (fun route ->
      let profile_text = Runner.Route.route_profile_id route in
      let profile = profile_of_route route in
      incr attempted;
      let required = Seam.required_vector_count profile in
      if required <= 0 then
        record profile_text "census" "missing-required-vectors" profile_text
          "route has no census-required vectors";
      let run_generation ~jobs ~label ~leaf ~generation =
        reset_workspace workspace;
        try
          let captured = ref None in
          let on_published = Option.map (fun _ generation -> captured := Some generation) producer in
          match
            publish_one ?on_published ~jobs ~bin:(ensure_isolated_closure ()).bin
              ~generation_label:label ~workspace loaded profile
              destination_parent leaf
          with
          | Error error ->
              record profile_text generation (Seam.error_code error)
                (Seam.error_location error) (Seam.error_message error);
              None
          | Ok (bundle, publication, observations) ->
              let unique = assert_unique_ids observations in
              let count = vector_count bundle in
              if count <> required || unique <> required then
                record profile_text generation "vector-cardinality"
                  profile_text
                  (Printf.sprintf "required=%d sealed=%d unique=%d" required
                     count unique);
              Some (bundle, publication, !captured)
        with exn ->
          record profile_text generation "exception" profile_text
            (Printexc.to_string exn);
          None
      in
      let first =
        run_generation ~jobs:1
          ~label:("live-d123-gen-a-" ^ profile_text)
          ~leaf:(leaf_of profile "gen-a") ~generation:"A"
      in
      (match first with
      | Some (bundle, _, _) ->
          gen_a_vectors := !gen_a_vectors + vector_count bundle;
          gen_a_cases := !gen_a_cases + 2
      | None -> ());
      reset_workspace workspace;
      if Sys.file_exists workspace then
        record profile_text "A" "workspace-residue" workspace
          "generation A left workspace residue";
      let second =
        run_generation ~jobs:8
          ~label:("live-d123-gen-b-" ^ profile_text)
          ~leaf:(leaf_of profile "gen-b") ~generation:"B"
      in
      (match second with
      | Some (bundle, _, _) ->
          gen_b_vectors := !gen_b_vectors + vector_count bundle;
          gen_b_cases := !gen_b_cases + 2
      | None -> ());
      (match first, second with
      | Some (left, publication_a, generation_a), Some (right, publication_b, generation_b) ->
          (match R5.seal left.publication_input right.publication_input with
          | Ok reproducible ->
              (match producer with
               | None -> ()
               | Some producer ->
                   (try Qualification_producer.add producer ~route ~reproducible
                       ~publication_a ~publication_b
                       ~generation_a:(Option.get generation_a) ~generation_b:(Option.get generation_b)
                    with error -> record profile_text "export" "candidate-rejected" profile_text
                        (Printexc.to_string error)));
              root_rows :=
                `Assoc
                  [
                    ("route_profile_id", `String profile_text);
                    ( "publication_input_root_a",
                      `String
                        (Evidence.Sha256_hex.to_string
                           (D3_input.Accepted.fact_root
                              left.publication_input)) );
                    ( "publication_input_root_b",
                      `String
                        (Evidence.Sha256_hex.to_string
                           (D3_input.Accepted.fact_root
                              right.publication_input)) );
                    ( "reproducibility_root",
                      `String
                        (Evidence.Sha256_hex.to_string
                           (R5.Reproducible.sha256 reproducible)) );
                  ]
                :: !root_rows
          | Error error ->
              let detail =
                match R5.error_code error with
                | R5.R4_fact_mismatch ->
                    R5.error_message error ^ " :: "
                    ^ String.concat " | " (r4_diff left right)
                | _ -> R5.error_message error
              in
              record profile_text "R5"
                (R5.string_of_error_code (R5.error_code error))
                profile_text detail)
      | _ -> ());
      reset_workspace workspace;
      if Sys.file_exists workspace then
        record profile_text "B" "workspace-residue" workspace
          "generation B left workspace residue")
    routes;
  let rows =
    List.rev !mismatches
    |> List.map (fun (profile, generation, code, location, message) ->
           Printf.sprintf "%s [%s] %s at %s: %s" profile generation code
             location message)
  in
  let summary =
    Printf.sprintf
      "attempted=%d/40 gen-A-cases=%d gen-B-cases=%d gen-A-vectors=%d \
       gen-B-vectors=%d (required 568 each) mismatches=%d"
      !attempted !gen_a_cases !gen_b_cases !gen_a_vectors !gen_b_vectors
      (List.length !mismatches)
  in
  if !mismatches <> [] || !gen_a_vectors <> 568 || !gen_b_vectors <> 568
     || !attempted <> 40
  then assert_failure (String.concat "\n" (summary :: rows))
  else (
    let roots =
      `Assoc
        [
          ("schema", `String "cabol.family.d123-live-roots/1");
          ("attempted", `Int !attempted);
          ("gen_a_vectors", `Int !gen_a_vectors);
          ("gen_b_vectors", `Int !gen_b_vectors);
          ("routes", `List (List.rev !root_rows));
        ]
    in
    write_json evidence_roots_path roots;
    assert_equal ~msg:"forty retained R5 roots" 40 (List.length !root_rows);
    Printf.printf "%s\n%!" summary;
    Option.iter Qualification_producer.finish producer)

let compose_karda ?mutant observations snapshot =
  Seam.compose_route ?mutant ~generation_label:"live-d123-mutant" ~snapshot
    ~route_profile_id:karda_fc00_profile
    ~expected_executable:(installed_executable karda_fc00_profile)
    ~retained_observations:observations ()

let with_karda_snapshot action =
  with_temp @@ fun root ->
  with_install_path @@ fun () ->
  let loaded = loaded_census () in
  let workspace = Filename.concat root "route" in
  let plan = stage_and_prepare ~workspace loaded karda_fc00_profile in
  let run, snapshot = execute_and_snapshot plan in
  Fun.protect
    ~finally:(fun () -> ignore (D2.Run.release run))
    (fun () -> action loaded root run snapshot)

let test_protocol_fake_is_rejected _ =
  with_temp @@ fun root ->
  with_protocol_fake_path root @@ fun () ->
  let loaded = loaded_census () in
  let workspace = Filename.concat root "fake" in
  let plan = stage_and_prepare ~workspace loaded karda_fc00_profile in
  let run, snapshot = execute_and_snapshot plan in
  match
    compose_karda [||] snapshot
  with
  | Ok _ ->
      ignore (D2.Run.release run);
      assert_failure "protocol fake must not seal live evidence"
  | Error error ->
      ignore (D2.Run.release run);
      assert_equal ~printer:Fun.id "wrong-executable" (Seam.error_code error)

let test_wrong_profile_identity _ =
  with_karda_snapshot @@ fun _loaded _root run snapshot ->
  ignore run;
  match
    Seam.compose_route ~generation_label:"live-d123-wrong-profile" ~snapshot
      ~route_profile_id:pascard_fc00_profile
      ~expected_executable:(installed_executable pascard_fc00_profile)
      ~retained_observations:[||] ()
  with
  | Ok _ -> assert_failure "wrong profile must not seal"
  | Error error ->
      assert_equal ~printer:Fun.id "route-profile-mismatch"
        (Seam.error_code error)

let test_wrong_executable_identity _ =
  with_karda_snapshot @@ fun _loaded _root run snapshot ->
  ignore run;
  match
    Seam.compose_route ~generation_label:"live-d123-wrong-exe" ~snapshot
      ~route_profile_id:karda_fc00_profile
      ~expected_executable:(installed_executable pascard_fc00_profile)
      ~retained_observations:[||] ()
  with
  | Ok _ -> assert_failure "wrong executable must not seal"
  | Error error ->
      assert_equal ~printer:Fun.id "wrong-executable" (Seam.error_code error)

let test_borrowed_artifact _ =
  with_temp @@ fun root ->
  with_install_path @@ fun () ->
  let loaded = loaded_census () in
  let pascard_workspace = Filename.concat root "pascard" in
  let pascard_plan =
    stage_and_prepare ~workspace:pascard_workspace loaded pascard_fc00_profile
  in
  let pascard_run, pascard_snapshot = execute_and_snapshot pascard_plan in
  let borrowed =
    match pretty_bytes pascard_snapshot with
    | Some bytes -> bytes
    | None -> assert_failure "pascard FC00 pretty UPLC bytes are absent"
  in
  ignore (D2.Run.release pascard_run);
  let karda_workspace = Filename.concat root "karda" in
  let karda_plan =
    stage_and_prepare ~workspace:karda_workspace loaded karda_fc00_profile
  in
  let karda_run, karda_snapshot = execute_and_snapshot karda_plan in
  let observations =
    retained_observations ~snapshot:karda_snapshot ~profile:karda_fc00_profile ()
    |> get_ok_seam
  in
  match
    Seam.compose_route ~mutant:(Seam.Borrow_pretty borrowed)
      ~generation_label:"live-d123-borrowed" ~snapshot:karda_snapshot
      ~route_profile_id:karda_fc00_profile
      ~expected_executable:(installed_executable karda_fc00_profile)
      ~retained_observations:observations ()
  with
  | Error error ->
      ignore (D2.Run.release karda_run);
      assert_failure
        ("borrowed compose failed early: " ^ Seam.error_code error ^ ": "
       ^ Seam.error_message error)
  | Ok bundle ->
      let destination_parent = Filename.concat root "published" in
      Unix.mkdir destination_parent 0o700;
      match
        Seam.publish_bundle ~destination_parent ~destination_leaf:"borrowed"
          ~bundle ~run:karda_run
      with
      | Ok _ ->
          ignore (D2.Run.release karda_run);
          assert_failure "borrowed artifact must not publish"
      | Error error ->
          ignore (D2.Run.release karda_run);
          assert_equal ~printer:Fun.id "artifact-evidence-mismatch"
            (Seam.error_code error)

let test_missing_empty_stub_outputs _ =
  with_karda_snapshot @@ fun _loaded _root run snapshot ->
  ignore run;
  let observations =
    retained_observations ~snapshot ~profile:karda_fc00_profile ()
    |> get_ok_seam
  in
  (match compose_karda ~mutant:Seam.Missing_pretty observations snapshot with
  | Ok _ -> assert_failure "missing pretty must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "missing-artifact" (Seam.error_code error));
  (match compose_karda ~mutant:Seam.Empty_pretty observations snapshot with
  | Ok _ -> assert_failure "empty pretty must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "empty-bytes" (Seam.error_code error));
  match compose_karda ~mutant:Seam.Stub_blueprint observations snapshot with
  | Ok _ -> assert_failure "stub blueprint must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "stub-artifact" (Seam.error_code error)

let test_source_path_and_digest _ =
  with_karda_snapshot @@ fun _loaded _root run snapshot ->
  ignore run;
  let observations =
    retained_observations ~snapshot ~profile:karda_fc00_profile ()
    |> get_ok_seam
  in
  match compose_karda ~mutant:Seam.Mutate_source_path observations snapshot with
  | Ok _ -> assert_failure "mutated source path must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "source-path-mismatch" (Seam.error_code error)

let test_source_byte_rejected_at_publish _ =
  with_temp @@ fun root ->
  with_install_path @@ fun () ->
  let loaded = loaded_census () in
  let workspace = Filename.concat root "route" in
  let plan = stage_and_prepare ~workspace loaded karda_fc00_profile in
  let run, snapshot = execute_and_snapshot plan in
  let observations =
    retained_observations ~snapshot ~profile:karda_fc00_profile ()
    |> get_ok_seam
  in
  match
    Seam.compose_route ~mutant:Seam.Mutate_source_bytes
      ~generation_label:"live-d123-source-bytes" ~snapshot
      ~route_profile_id:karda_fc00_profile
      ~expected_executable:(installed_executable karda_fc00_profile)
      ~retained_observations:observations ()
  with
  | Error error ->
      ignore (D2.Run.release run);
      assert_failure
        ("source-byte compose failed: " ^ Seam.error_code error)
  | Ok bundle ->
      let destination_parent = Filename.concat root "published" in
      Unix.mkdir destination_parent 0o700;
      match
        Seam.publish_bundle ~destination_parent ~destination_leaf:"source-bytes"
          ~bundle ~run
      with
      | Ok _ ->
          ignore (D2.Run.release run);
          assert_failure "mutated source digest must not publish"
      | Error error ->
          ignore (D2.Run.release run);
          assert_bool "source digest/evidence mismatch"
            (let code = Seam.error_code error in
             code = "source-evidence-mismatch" || code = "source-identity-mismatch")

let test_diagnostic_mutants _ =
  with_karda_snapshot @@ fun _loaded _root run snapshot ->
  ignore run;
  let observations =
    retained_observations ~snapshot ~profile:karda_fc00_profile ()
    |> get_ok_seam
  in
  (match compose_karda ~mutant:Seam.Drop_diagnostic_lf observations snapshot with
  | Ok _ -> assert_failure "unterminated diagnostic must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "invalid-route-diagnostic-termination"
        (Seam.error_code error));
  (match
     compose_karda ~mutant:Seam.Invalid_stdout_nonempty observations snapshot
   with
  | Ok _ -> assert_failure "invalid stdout must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "invalid-route-stdout-not-empty"
        (Seam.error_code error));
  (match
     compose_karda ~mutant:Seam.Mutate_diagnostic_code observations snapshot
   with
  | Ok _ -> assert_failure "mutated diagnostic code must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "diagnostic-code-mismatch"
        (Seam.error_code error));
  match compose_karda ~mutant:Seam.Mutate_diagnostic_span observations snapshot with
  | Ok _ -> assert_failure "mutated diagnostic span must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "diagnostic-span-mismatch"
        (Seam.error_code error)

let test_retained_byte_and_tool_mutants _ =
  with_karda_snapshot @@ fun _loaded _root run snapshot ->
  ignore run;
  let observations =
    retained_observations ~snapshot ~profile:karda_fc00_profile ()
    |> get_ok_seam
  in
  let first = observations.(0) in
  let frozen =
    match Hashtbl.find_opt frozen_cases first.vector_id with
    | Some value -> value
    | None -> assert_failure ("frozen vector missing: " ^ first.vector_id)
  in
  assert_equal ~msg:"expected input digest is the frozen C32 input_sha256"
    frozen.Frozen.input_sha256 first.Seam.expected_input_sha256;
  assert_bool "frozen input_sha256 is not raw SHA-256 of the observed bytes"
    (not
       (String.equal first.Seam.expected_input_sha256
          (Cabol_common.Sha256.hex_bytes first.Seam.input_bytes)));
  assert_equal ~msg:"C32 digest of frozen JSON matches input_sha256"
    frozen.Frozen.input_sha256
    (Seam.c32_input_digest first.Seam.input_bytes);
  assert_bool "expected context bytes are the frozen argv"
    (Bytes.equal first.Seam.expected_context_bytes
       (Bytes.of_string frozen.Frozen.pluc_argument_bytes));
  let mutate_first f =
    let copy = Array.copy observations in
    copy.(0) <- f copy.(0);
    copy
  in
  (match
     compose_karda
       (mutate_first (fun observation ->
            { observation with
              input_bytes =
                (let bytes = Bytes.copy observation.input_bytes in
                 Bytes.set bytes 0
                   (Char.chr (Char.code (Bytes.get bytes 0) lxor 1));
                 bytes) }))
       snapshot
   with
  | Ok _ ->
      assert_failure
        "mutated retained input must be rejected against the frozen digest"
  | Error error ->
      assert_equal ~printer:Fun.id "retained-input-digest-mismatch"
        (Seam.error_code error));
  (match
     compose_karda
       (mutate_first (fun observation ->
            { observation with
              context_bytes =
                (let bytes = Bytes.copy observation.context_bytes in
                 Bytes.set bytes 0
                   (Char.chr (Char.code (Bytes.get bytes 0) lxor 1));
                 bytes) }))
       snapshot
   with
  | Ok _ ->
      assert_failure
        "mutated retained context must be rejected against the frozen argv bytes"
  | Error error ->
      assert_equal ~printer:Fun.id "retained-context-bytes-mismatch"
        (Seam.error_code error));
  (match
     compose_karda
       (mutate_first (fun observation ->
            { observation with tool_name = "not-pluc" }))
       snapshot
   with
  | Ok _ -> assert_failure "wrong tool name must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "tool-name-mismatch" (Seam.error_code error));
  match
    compose_karda
      (mutate_first (fun observation ->
           { observation with tool_version = Some "mutant-version" }))
      snapshot
  with
  | Ok _ -> assert_failure "wrong tool version must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "tool-version-mismatch" (Seam.error_code error)

let test_outcome_and_vector_set_mutants _ =
  with_karda_snapshot @@ fun _loaded _root run snapshot ->
  ignore run;
  let observations =
    retained_observations ~snapshot ~profile:karda_fc00_profile ()
    |> get_ok_seam
  in
  let flip_actual (observation : Seam.retained_observation) =
    { observation with
      actual =
        (match observation.actual with
        | Seam.Actual_accept -> Seam.Actual_reject
        | Seam.Actual_reject -> Seam.Actual_accept
        | other -> other) }
  in
  (match
     compose_karda
       (Array.mapi
          (fun index observation ->
            if index = 0 then flip_actual observation else observation)
          observations)
       snapshot
   with
  | Ok _ -> assert_failure "mutated actual must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "outcome-mismatch" (Seam.error_code error));
  (match compose_karda [||] snapshot with
  | Ok _ -> assert_failure "empty observations must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "missing-vector" (Seam.error_code error));
  (match
     compose_karda
       (Array.append observations [| observations.(0) |])
       snapshot
   with
  | Ok _ -> assert_failure "duplicate vector must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "duplicate-vector" (Seam.error_code error));
  match
    compose_karda
      (Array.mapi
         (fun index (observation : Seam.retained_observation) ->
           if index = 0 then { observation with vector_id = "not-a-census-vector" }
           else observation)
         observations)
      snapshot
  with
  | Ok _ -> assert_failure "unexpected vector must fail"
  | Error error ->
      assert_equal ~printer:Fun.id "unexpected-vector" (Seam.error_code error)

let test_duplicated_generation_r5 _ =
  with_temp @@ fun root ->
  with_install_path @@ fun () ->
  let loaded = loaded_census () in
  let destination_parent = Filename.concat root "published" in
  Unix.mkdir destination_parent 0o700;
  let workspace = Filename.concat root "generation" in
  let first, _, _ =
    publish_one_ok ~jobs:1 ~generation_label:"live-d123-same-generation"
      ~workspace loaded karda_fc00_profile destination_parent "dup-a"
  in
  remove_tree workspace;
  let second, _, _ =
    publish_one_ok ~jobs:8 ~generation_label:"live-d123-same-generation"
      ~workspace loaded karda_fc00_profile destination_parent "dup-b"
  in
  match R5.seal first.publication_input second.publication_input with
  | Ok _ -> assert_failure "identical generation labels must not seal R5"
  | Error error ->
      assert_equal ~printer:Fun.id "generation-not-distinct"
        (R5.string_of_error_code (R5.error_code error))

let test_publication_collision_and_receipt _ =
  with_temp @@ fun root ->
  with_install_path @@ fun () ->
  let loaded = loaded_census () in
  let destination_parent = Filename.concat root "published" in
  Unix.mkdir destination_parent 0o700;
  let workspace = Filename.concat root "generation" in
  let first, publication, _ =
    publish_one_ok ~generation_label:"live-d123-collision-1" ~workspace loaded
      karda_fc00_profile destination_parent "same-leaf"
  in
  remove_tree workspace;
  let plan = stage_and_prepare ~workspace loaded karda_fc00_profile in
  let run, snapshot = execute_and_snapshot plan in
  let observations =
    retained_observations ~snapshot ~profile:karda_fc00_profile ()
    |> get_ok_seam
  in
  let bundle =
    Seam.compose_route ~generation_label:"live-d123-collision-2" ~snapshot
      ~route_profile_id:karda_fc00_profile
      ~expected_executable:(installed_executable karda_fc00_profile)
      ~retained_observations:observations ()
    |> get_ok_seam
  in
  (match
     Seam.publish_bundle ~destination_parent ~destination_leaf:"same-leaf"
       ~bundle ~run
   with
  | Ok _ ->
      ignore (D2.Run.release run);
      assert_failure "publication must not overwrite a destination"
  | Error error ->
      ignore (D2.Run.release run);
      assert_equal ~printer:Fun.id "destination-exists" (Seam.error_code error));
  let receipt_path = D3.Publication.receipt_path publication in
  let original = In_channel.with_open_bin receipt_path In_channel.input_all in
  write receipt_path (original ^ "mutant");
  match
    D3.validate_against ~evidence:first.publication_input
      ~directory:(D3.Publication.directory publication)
  with
  | Ok _ -> assert_failure "altered receipt must fail validation"
  | Error error ->
      assert_bool "altered receipt is rejected"
        (let code = D3.error_code error in
         code = "publication-file-changed" || code = "receipt-schema"
         || code = "publication-file-identity" || code <> "")

let test_karda_invalid_oracle_is_route_specific _ =
  let loaded = loaded_census () in
  let karda_routes =
    List.filter
      (fun route -> String.equal (Runner.Route.language_id route) "karda")
      (Runner.routes loaded)
  in
  assert_equal 10 (List.length karda_routes);
  List.iter
    (fun route ->
      let cell = String.lowercase_ascii (Runner.Route.policy route) in
      let variant = Runner.Route.variant route in
      let positive = Runner.Source.bytes (Runner.Route.compile_source route) in
      (* FAM-1 retirement (lane 90 r2 item 5): locked-owned mutants die
         in the locked lexer — KARD-E2800 at the mutant line, col 1. *)
      let expected_code, expected_column_end = ("KARD-E2800", 1) in
      match
        Seam.expected_invalid_diagnostic ~language:"karda" ~cell ~variant
          ~positive_source:positive
      with
      | Error error ->
          assert_failure
            (Runner.Route.route_profile_id route ^ ": "
           ^ Seam.error_code error ^ ": " ^ Seam.error_message error)
      | Ok (code, line_start, column_start, line_end, column_end) ->
          let newlines =
            Bytes.fold_left
              (fun count character ->
                if character = '\n' then count + 1 else count)
              0 positive
          in
          let mutation_line = newlines + 2 in
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " code")
            expected_code code;
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " line")
            mutation_line line_start;
          assert_equal mutation_line line_end;
          assert_equal 1 column_start;
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " column_end")
            expected_column_end column_end)
    karda_routes

let test_adabasic_invalid_oracle_is_unsupported_char _ =
  let loaded = loaded_census () in
  let ada_routes =
    List.filter
      (fun route -> String.equal (Runner.Route.language_id route) "adabasic")
      (Runner.routes loaded)
  in
  assert_equal 10 (List.length ada_routes);
  List.iter
    (fun route ->
      let cell = String.lowercase_ascii (Runner.Route.policy route) in
      let variant = Runner.Route.variant route in
      let positive = Runner.Source.bytes (Runner.Route.compile_source route) in
      match
        Seam.expected_invalid_diagnostic ~language:"adabasic" ~cell ~variant
          ~positive_source:positive
      with
      | Error error ->
          assert_failure
            (Runner.Route.route_profile_id route ^ ": "
           ^ Seam.error_code error ^ ": " ^ Seam.error_message error)
      | Ok (code, line_start, column_start, line_end, column_end) ->
          let newlines =
            Bytes.fold_left
              (fun count character ->
                if character = '\n' then count + 1 else count)
              0 positive
          in
          let mutation_line = newlines + 2 in
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " code")
            "ABAS-E-UNSUPPORTED-CHAR" code;
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " line")
            mutation_line line_start;
          assert_equal mutation_line line_end;
          assert_equal 1 column_start;
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " column_end")
            2 column_end)
    ada_routes

let test_pascard_invalid_oracle_is_ep_e001 _ =
  let loaded = loaded_census () in
  let pascard_routes =
    List.filter
      (fun route -> String.equal (Runner.Route.language_id route) "pascard")
      (Runner.routes loaded)
  in
  assert_equal 10 (List.length pascard_routes);
  List.iter
    (fun route ->
      let cell = String.lowercase_ascii (Runner.Route.policy route) in
      let variant = Runner.Route.variant route in
      let positive = Runner.Source.bytes (Runner.Route.compile_source route) in
      match
        Seam.expected_invalid_diagnostic ~language:"pascard" ~cell ~variant
          ~positive_source:positive
      with
      | Error error ->
          assert_failure
            (Runner.Route.route_profile_id route ^ ": "
           ^ Seam.error_code error ^ ": " ^ Seam.error_message error)
      | Ok (code, line_start, column_start, line_end, column_end) ->
          let newlines =
            Bytes.fold_left
              (fun count character ->
                if character = '\n' then count + 1 else count)
              0 positive
          in
          let mutation_line = newlines + 2 in
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " code")
            "PASC-EP-E001" code;
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " line")
            mutation_line line_start;
          assert_equal mutation_line line_end;
          assert_equal 1 column_start;
          assert_equal ~msg:(Runner.Route.route_profile_id route ^ " column_end")
            2 column_end)
    pascard_routes

let read_file path = In_channel.with_open_bin path In_channel.input_all

let find_on_path name =
  let path = Option.value ~default:"" (Sys.getenv_opt "PATH") in
  let rec loop = function
    | [] -> None
    | "" :: rest -> loop rest
    | directory :: rest ->
        let candidate = Filename.concat directory name in
        if Sys.file_exists candidate then Some candidate else loop rest
  in
  loop (String.split_on_char ':' path)

let run_argv ~stdout_path ~stderr_path argv =
  if Array.length argv = 0 then assert_failure "empty argv"
  else
    let stdout_fd =
      Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
    in
    let stderr_fd =
      Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
    in
    let pid =
      Unix.create_process argv.(0) argv Unix.stdin stdout_fd stderr_fd
    in
    Unix.close stdout_fd;
    Unix.close stderr_fd;
    match snd (Unix.waitpid [] pid) with
    | Unix.WEXITED code -> code
    | Unix.WSIGNALED signal ->
        assert_failure
          (argv.(0) ^ " signaled " ^ string_of_int signal)
    | Unix.WSTOPPED signal ->
        assert_failure
          (argv.(0) ^ " stopped " ^ string_of_int signal)

let git_executable () =
  match find_on_path "git" with
  | Some path -> path
  | None -> assert_failure "git is not on PATH"

let git_run ~repo args =
  with_temp @@ fun root ->
  let stdout_path = Filename.concat root "stdout" in
  let stderr_path = Filename.concat root "stderr" in
  let argv = Array.of_list (git_executable () :: "-C" :: repo :: args) in
  let code = run_argv ~stdout_path ~stderr_path argv in
  (code, read_file stdout_path, read_file stderr_path)

let git_capture ?(trim = true) ~repo args =
  let code, stdout, stderr = git_run ~repo args in
  if code <> 0 then
    assert_failure
      (String.concat " " ("git" :: "-C" :: repo :: args)
      ^ " exited " ^ string_of_int code ^ ": " ^ stderr)
  else if trim then String.trim stdout
  else stdout

let git_ok ~repo args =
  let body = git_capture ~repo args in
  body

let frontend_names = [ "pascard"; "adabasic"; "karda"; "cardalog" ]

let hash_installed_executable bin name =
  match executable_closure_of_install ~bin ~source_tree:"" name with
  | Ok binding -> binding.sha256
  | Error reason -> assert_failure reason

let write_closure_marker ~path ~tree ~bin =
  let lines =
    tree
    :: List.map
         (fun name -> name ^ " " ^ hash_installed_executable bin name)
         frontend_names
  in
  write path (String.concat "\n" lines ^ "\n")

let parse_closure_marker path =
  if not (Sys.file_exists path) then None
  else
    let lines =
      read_file path |> String.split_on_char '\n'
      |> List.filter (fun line -> String.length (String.trim line) > 0)
    in
    match lines with
    | tree :: rest when String.length tree = 40 ->
        let hashes =
          List.filter_map
            (fun line ->
              match String.split_on_char ' ' (String.trim line) with
              | [ name; sha ] when String.length sha = 64 -> Some (name, sha)
              | _ -> None)
            rest
        in
        if List.length hashes = List.length frontend_names then
          Some (tree, hashes)
        else None
    | _ -> None

let tar_executable () =
  match find_on_path "tar" with Some path -> path | None -> "/usr/bin/tar"

let dune_executable () =
  match find_on_path "dune" with
  | Some path -> path
  | None -> assert_failure "dune is not on PATH"

let run_cwd ~cwd ~stdout_path ~stderr_path argv =
  let previous = Sys.getcwd () in
  Sys.chdir cwd;
  Fun.protect
    ~finally:(fun () -> Sys.chdir previous)
    (fun () -> run_argv ~stdout_path ~stderr_path argv)

let build_isolated_closure () =
  let commit = git_capture ~repo:repo_root [ "rev-parse"; "HEAD" ] in
  let tree = git_capture ~repo:repo_root [ "write-tree" ] in
  let dest =
    Filename.concat (Filename.get_temp_dir_name ())
      ("cabol-d123-closure-" ^ tree)
  in
  let bin = Filename.concat dest "_build/install/default/bin" in
  let marker = Filename.concat dest ".cabol-d123-closure" in
  let lock_path = dest ^ ".lock" in
  let live_hashes () =
    List.map
      (fun name -> (name, hash_installed_executable bin name))
      frontend_names
  in
  let is_ready () =
    let binaries_present =
      List.for_all
        (fun name -> Sys.file_exists (Filename.concat bin name))
        frontend_names
    in
    match parse_closure_marker marker with
    | Some (marked_tree, hashes)
      when binaries_present && String.equal marked_tree tree
           && hashes = live_hashes () ->
        Some hashes
    | _ -> None
  in
  let build_fresh () =
    if Sys.file_exists dest then remove_tree dest;
    Unix.mkdir dest 0o700;
    let common =
      git_capture ~repo:repo_root [ "rev-parse"; "--git-common-dir" ]
    in
    let common =
      if Filename.is_relative common then Filename.concat repo_root common
      else common
    in
    let tarball = Filename.concat dest "closure.tar" in
    let stdout_path = Filename.concat dest "archive.stdout" in
    let stderr_path = Filename.concat dest "archive.stderr" in
    let code =
      run_argv ~stdout_path ~stderr_path
        [| git_executable (); "--git-dir"; common; "archive"; "--format=tar";
           "-o"; tarball; tree |]
    in
    if code <> 0 then
      assert_failure ("git archive failed: " ^ read_file stderr_path);
    let code =
      run_argv ~stdout_path ~stderr_path
        [| tar_executable (); "-C"; dest; "-xf"; tarball |]
    in
    if code <> 0 then
      assert_failure ("tar extract failed: " ^ read_file stderr_path);
    Unix.unlink tarball;
    let code =
      run_cwd ~cwd:dest ~stdout_path ~stderr_path
        [| dune_executable (); "build"; "-j"; "1"; "@install" |]
    in
    if code <> 0 then
      assert_failure
        ("isolated dune build @install failed: " ^ read_file stderr_path);
    write_closure_marker ~path:marker ~tree ~bin;
    live_hashes ()
  in
  (* The default processes runner forces the isolated-closure lazy in every
     worker at once. The workers share one deterministic dest, so the
     check-and-rebuild must be serialized: concurrent remove_tree / git
     archive / tar extract / unlink races make the loser die with ENOENT on
     closure.tar, and every later closure test in that worker re-raises the
     memoized failure. lockf releases when the holder exits, so a killed
     worker cannot wedge later runs. *)
  let hashes =
    let lock_fd =
      Unix.openfile lock_path [ Unix.O_WRONLY; Unix.O_CREAT ] 0o600
    in
    Fun.protect
      ~finally:(fun () -> Unix.close lock_fd)
      (fun () ->
        Unix.lockf lock_fd Unix.F_LOCK 0;
        (match is_ready () with
        | Some hashes -> hashes
        | None -> build_fresh ()))
  in
  let receipt =
    `Assoc
      [
        ("commit", `String commit);
        ("tree", `String tree);
        ( "executables",
          `List
            (List.map
               (fun (name, sha) ->
                 `Assoc [ ("name", `String name); ("sha256", `String sha) ])
               hashes) );
      ]
  in
  write_json candidate_tree_receipt_path receipt;
  { root = dest; bin; commit; tree; executable_sha256 = hashes }

let isolated_closure_once = lazy (build_isolated_closure ())

let () =
  ensure_isolated_closure_ref := fun () -> Lazy.force isolated_closure_once

let has_prefix prefix value =
  let n = String.length prefix in
  String.length value >= n && String.sub value 0 n = prefix

type worktree_provenance =
  | Provenance_accepted of { head : string; required : string }
  | Provenance_rejected of string

(* Fail-closed provenance: the required source/binary commit must exist
   in the candidate and must be an ancestor of HEAD. Exact-tip equality
   is not required. Production worktrees (named-bindings sources and
   integration binaries) must be clean. The synthetic dirty-tree case
   keeps [require_clean] so a dirty candidate is rejected. *)
let check_worktree_provenance ~require_clean ~repo ~required_commit =
  let code, head_raw, head_err = git_run ~repo [ "rev-parse"; "HEAD" ] in
  if code <> 0 then
    Provenance_rejected ("cannot read HEAD: " ^ String.trim head_err)
  else
    let head = String.trim head_raw in
    let code, required_raw, required_err =
      git_run ~repo
        [ "rev-parse"; "--verify"; required_commit ^ "^{commit}" ]
    in
    if code <> 0 then
      Provenance_rejected
        ("missing required commit " ^ required_commit ^ ": "
       ^ String.trim required_err)
    else
      let required = String.trim required_raw in
      let dirty =
        if not require_clean then Ok ()
        else
          let code, porcelain, status_err =
            git_run ~repo [ "status"; "--porcelain" ]
          in
          if code <> 0 then
            Error ("cannot read worktree status: " ^ String.trim status_err)
          else if String.trim porcelain <> "" then
            Error ("dirty tree at " ^ head ^ ":\n" ^ porcelain)
          else Ok ()
      in
      match dirty with
      | Error reason -> Provenance_rejected reason
      | Ok () ->
          let code, _, ancestor_err =
            git_run ~repo [ "merge-base"; "--is-ancestor"; required; "HEAD" ]
          in
          if code = 0 then Provenance_accepted { head; required }
          else if code = 1 then
            Provenance_rejected
              ("required commit " ^ required
             ^ " is not an ancestor of HEAD " ^ head)
          else
            Provenance_rejected
              ("cannot test ancestry: " ^ String.trim ancestor_err)

let init_test_git repo =
  Unix.mkdir repo 0o700;
  ignore (git_ok ~repo [ "init"; "-b"; "master" ]);
  ignore (git_ok ~repo [ "config"; "user.name"; "cabol-test" ]);
  ignore (git_ok ~repo [ "config"; "user.email"; "cabol-test@example.com" ]);
  ignore (git_ok ~repo [ "config"; "commit.gpgsign"; "false" ])

let commit_relative ~repo ~relative ~contents ~message =
  write (Filename.concat repo relative) contents;
  ignore (git_ok ~repo [ "add"; "--"; relative ]);
  ignore (git_ok ~repo [ "commit"; "-m"; message ]);
  git_ok ~repo [ "rev-parse"; "HEAD" ]

let provenance_case label ok result =
  let rendered =
    match result with
    | Provenance_accepted { head; required } ->
        "accepted head=" ^ head ^ " required=" ^ required
    | Provenance_rejected reason -> "rejected " ^ reason
  in
  (ok, label ^ ": " ^ rendered)

type canonical_invalid_case = {
  language : string;
  cell : string;
  variant : string;
  source_path : string;
  executable_name : string;
  native_code : string;
  native_column_start : int;
  native_column_end : int;
}

(* Native family-diagnostic JSON after appending "\n@@@\n".
   CardaLog FC01 claim and FC07 gift are typed Syntax/Horn after D123, so
   the trailing mutant is CLOG-LC2-E-PARSE, not CLOG-SC-NARROW.
   Implementation rows 5 (FC01 PasCard port), 14 (FC01 CardaLog port),
   and 28 (FC05 PasCard vault action-dispatch) pin the same mutant shape:
   PasCard dies in the locked lexer (PASC-EP-E001 at (line,1,line,2)),
   CardaLog port dies in LC2 parse (CLOG-LC2-E-PARSE at (line,1,line,1)).
   Probed at HEAD via the installed executables before repinning. *)
let canonical_named_bindings_invalid_cases =
  [
    {
      language = "pascard";
      cell = "fc07";
      variant = "gift-simple";
      source_path =
        "examples/family/contracts/FC07-gift-simple/pascard/port.pascard";
      executable_name = "pascard";
      native_code = "PASC-EP-E001";
      native_column_start = 1;
      native_column_end = 2;
    };
    {
      language = "pascard";
      cell = "fc01";
      variant = "port";
      source_path =
        "examples/family/contracts/FC01-vesting/pascard/port.pascard";
      executable_name = "pascard";
      native_code = "PASC-EP-E001";
      native_column_start = 1;
      native_column_end = 2;
    };
    {
      language = "cardalog";
      cell = "fc01";
      variant = "port";
      source_path =
        "examples/family/contracts/FC01-vesting/cardalog/port.clog";
      executable_name = "cardalog";
      native_code = "CLOG-LC2-E-PARSE";
      native_column_start = 1;
      native_column_end = 1;
    };
    {
      language = "pascard";
      cell = "fc05";
      variant = "vault-claim-cancel";
      source_path =
        "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard";
      executable_name = "pascard";
      native_code = "PASC-EP-E001";
      native_column_start = 1;
      native_column_end = 2;
    };
    {
      language = "cardalog";
      cell = "fc01";
      variant = "claim";
      source_path =
        "examples/family/contracts/FC01-vesting/cardalog/claim.clog";
      executable_name = "cardalog";
      native_code = "CLOG-LC2-E-PARSE";
      native_column_start = 1;
      native_column_end = 1;
    };
    {
      language = "cardalog";
      cell = "fc02";
      variant = "hello-owner";
      source_path =
        "examples/family/contracts/FC02-hello-owner/cardalog/port.clog";
      executable_name = "cardalog";
      native_code = "CLOG-LC2-E-PARSE";
      native_column_start = 1;
      native_column_end = 1;
    };
    {
      language = "cardalog";
      cell = "fc07";
      variant = "gift-simple";
      source_path =
        "examples/family/contracts/FC07-gift-simple/cardalog/port.clog";
      executable_name = "cardalog";
      native_code = "CLOG-LC2-E-PARSE";
      native_column_start = 1;
      native_column_end = 1;
    };
  ]

let json_object_keys json =
  match json with
  | `Assoc fields -> List.map fst fields
  | _ -> []

let json_origin json =
  match json with
  | `Assoc fields -> (
      match List.assoc_opt "origin" fields with
      | Some (`String value) -> value
      | Some _ -> "non-string"
      | None -> "absent")
  | _ -> "not-object"

let _require_worktree_provenance ~require_clean ~label ~repo ~required_commit =
  match
    check_worktree_provenance ~require_clean ~repo ~required_commit
  with
  | Provenance_accepted { head; required } ->
      Printf.printf "%s provenance accepted head=%s required=%s\n%!" label head
        required
  | Provenance_rejected reason ->
      assert_failure (label ^ " provenance: " ^ reason)

let test_all_forty_profiles_two_generations ctxt =
  ignore (ensure_isolated_closure ());
  run_all_forty_profiles_two_generations ctxt

let test_canonical_source_shape_invalid_diagnostics _ =
  let closure = ensure_isolated_closure () in
  let reports =
    List.map
      (fun case ->
        let label =
          case.language ^ "." ^ case.cell ^ "." ^ case.variant ^ ".compile"
        in
        let positive =
          read_file (Filename.concat closure.root case.source_path)
        in
        let positive_bytes = Bytes.of_string positive in
        let invalid = positive ^ "\n@@@\n" in
        let executable =
          Filename.concat closure.bin case.executable_name
        in
        assert_bool (executable ^ " is installed") (Sys.file_exists executable);
        with_temp @@ fun root ->
        let source_path =
          Filename.concat root ("invalid" ^ Filename.extension case.source_path)
        in
        write source_path invalid;
        let art = Filename.concat root "artifacts" in
        Unix.mkdir art 0o700;
        let stdout_path = Filename.concat art "stdout" in
        let stderr_path = Filename.concat art "stderr" in
        let argv =
          [|
            executable;
            "compile";
            "--family-diagnostic";
            "--source";
            source_path;
            "--out";
            Filename.concat art "out.uplc";
            "--compact-out";
            Filename.concat art "out.compact.uplc";
            "--map";
            Filename.concat art "out.uplc.map";
            "--fingerprint";
            Filename.concat art "out.fingerprint";
            "--blueprint";
            Filename.concat art "out.blueprint";
          |]
        in
        let exit_code = run_argv ~stdout_path ~stderr_path argv in
        let stderr = read_file stderr_path in
        let stdout = read_file stdout_path in
        let body, terminated =
          if String.length stderr > 0 && stderr.[String.length stderr - 1] = '\n'
          then (String.sub stderr 0 (String.length stderr - 1), true)
          else (stderr, false)
        in
        let json = Yojson.Basic.from_string body in
        let keys = String.concat "," (json_object_keys json) in
        let origin = json_origin json in
        let diagnostic =
          match Evidence.Family_diagnostic_v1.of_json json with
          | Ok value -> value
          | Error error ->
              assert_failure
                (label ^ ": native diagnostic rejected: "
                ^ Evidence.Family_diagnostic_v1.string_of_error_code
                    (Evidence.Family_diagnostic_v1.error_code error)
                ^ ": "
                ^ Evidence.Family_diagnostic_v1.error_message error)
        in
        let observed_code =
          Evidence.Artifact_receipt_r2.Diagnostic_code.to_string
            (Evidence.Family_diagnostic_v1.code diagnostic)
        in
        let span = Evidence.Family_diagnostic_v1.span diagnostic in
        let observed_line_start = Evidence.Artifact_receipt_r2.Span.line_start span
        in
        let observed_column_start =
          Evidence.Artifact_receipt_r2.Span.column_start span
        in
        let observed_line_end = Evidence.Artifact_receipt_r2.Span.line_end span in
        let observed_column_end =
          Evidence.Artifact_receipt_r2.Span.column_end span
        in
        let newlines =
          Bytes.fold_left
            (fun count character ->
              if character = '\n' then count + 1 else count)
            0 positive_bytes
        in
        let mutation_line = newlines + 2 in
        let oracle =
          Seam.expected_invalid_diagnostic ~language:case.language
            ~cell:case.cell ~variant:case.variant
            ~positive_source:positive_bytes
        in
        let oracle_text =
          match oracle with
          | Error error ->
              "ERROR " ^ Seam.error_code error ^ ": " ^ Seam.error_message error
          | Ok (code, line_start, column_start, line_end, column_end) ->
              Printf.sprintf "%s %d,%d,%d,%d" code line_start column_start
                line_end column_end
        in
        let native_ok =
          exit_code = 2 && stdout = "" && terminated
          && String.equal observed_code case.native_code
          && observed_line_start = mutation_line
          && observed_line_end = mutation_line
          && observed_column_start = case.native_column_start
          && observed_column_end = case.native_column_end
          && String.equal origin "absent"
        in
        let oracle_ok =
          match oracle with
          | Error _ -> false
          | Ok (code, line_start, column_start, line_end, column_end) ->
              String.equal code case.native_code
              && line_start = mutation_line && line_end = mutation_line
              && column_start = case.native_column_start
              && column_end = case.native_column_end
        in
        let report =
          Printf.sprintf
            "%s\n  native JSON: %s\n  keys=%s origin=%s exit=%d stdout_bytes=%d\n  native: %s %d,%d,%d,%d (mutation_line=%d)\n  oracle: %s"
            label body keys origin exit_code (String.length stdout)
            observed_code observed_line_start observed_column_start
            observed_line_end observed_column_end mutation_line oracle_text
        in
        (native_ok && oracle_ok, report))
      canonical_named_bindings_invalid_cases
  in
  let any_fail = List.exists (fun (ok, _) -> not ok) reports in
  let body = String.concat "\n" (List.map snd reports) in
  if any_fail then
    assert_failure
      ("canonical named-bindings d17cb55fd invalid diagnostics mismatch\n"
     ^ body)
  else Printf.printf "%s\n%!" body

let test_worktree_provenance_accepts_descendant_rejects_missing _ =
  (* Provenance characterization uses synthetic repos, not sibling trees. *)
  let _required_production =
    git_capture ~repo:repo_root [ "rev-parse"; "HEAD" ]
  in
  with_temp @@ fun root ->
  let descendant_repo = Filename.concat root "descendant" in
  init_test_git descendant_repo;
  let required =
    commit_relative ~repo:descendant_repo ~relative:"source.clog"
      ~contents:"required-source\n" ~message:"required source and binary commit"
  in
  let _descendant =
    commit_relative ~repo:descendant_repo ~relative:"source.clog"
      ~contents:"required-source\nforward-cherry-pick\n"
      ~message:"forward descendant that still contains the required commit"
  in
  let missing_repo = Filename.concat root "missing" in
  init_test_git missing_repo;
  let _other =
    commit_relative ~repo:missing_repo ~relative:"other.clog"
      ~contents:"unrelated\n" ~message:"unrelated history"
  in
  let exact_repo = Filename.concat root "exact" in
  init_test_git exact_repo;
  let exact_required =
    commit_relative ~repo:exact_repo ~relative:"source.clog"
      ~contents:"required-source\n" ~message:"required at HEAD"
  in
  write (Filename.concat exact_repo "source.clog") "required-source\ndirty\n";
  let reports =
    [
      (let result =
         check_worktree_provenance ~require_clean:true ~repo:descendant_repo
           ~required_commit:required
       in
       match result with
       | Provenance_accepted { required = got; _ } when String.equal got required
         ->
           provenance_case "descendant with required commit, clean" true result
       | _ ->
           provenance_case
             "descendant with required commit, clean must be accepted" false
             result);
      (let result =
         check_worktree_provenance ~require_clean:true ~repo:missing_repo
           ~required_commit:required
       in
       match result with
       | Provenance_rejected reason
         when String.length reason > 0
              && (has_prefix "missing required commit" reason
                 || has_prefix "required commit" reason) ->
           provenance_case "candidate missing required commit" true result
       | _ ->
           provenance_case "candidate missing required commit must be rejected"
             false result);
      (let result =
         check_worktree_provenance ~require_clean:true ~repo:exact_repo
           ~required_commit:exact_required
       in
       match result with
       | Provenance_rejected reason when has_prefix "dirty tree" reason ->
           provenance_case "required HEAD with dirty tree" true result
       | _ ->
           provenance_case "required HEAD with dirty tree must be rejected" false
             result);
    ]
  in
  let any_fail = List.exists (fun (ok, _) -> not ok) reports in
  let body = String.concat "\n" (List.map snd reports) in
  if any_fail then
    assert_failure
      ("worktree provenance must accept a clean descendant that contains the\n"
     ^ "required source/binary commit and reject a candidate that lacks it\n"
     ^ body)
  else Printf.printf "%s\n%!" body

let test_review_ignored_install_executables_are_unproven _ =
  let closure = ensure_isolated_closure () in
  assert_equal ~msg:"closure tree id length" 40 (String.length closure.tree);
  List.iter
    (fun (name, recorded) ->
      match
        executable_closure_of_install ~bin:closure.bin
          ~source_tree:closure.tree name
      with
      | Ok binding ->
          assert_equal ~msg:(name ^ " source tree") closure.tree
            binding.source_tree;
          assert_equal ~msg:(name ^ " recorded sha256") recorded binding.sha256
      | Error reason ->
          assert_failure
            (name ^ " executable is not bound to a pinned source tree: "
           ^ reason))
    closure.executable_sha256

let test_review_canonical_census_must_be_exact _ =
  let closure = ensure_isolated_closure () in
  let coverage =
    Filename.concat closure.root "test/family/family_contract_coverage.json"
  in
  match Runner.load_file ~repo_root:closure.root coverage with
  | Error error ->
      assert_failure
        (Runner.error_code error ^ " at " ^ Runner.error_location error ^ ": "
       ^ Runner.error_message error)
  | Ok loaded ->
      assert_equal ~msg:"forty exact census routes" 40
        (List.length (Runner.routes loaded))

let test_review_source_pin_must_be_exact_head _ =
  let closure = ensure_isolated_closure () in
  let head = git_capture ~repo:repo_root [ "rev-parse"; "HEAD" ] in
  let staged_tree = git_capture ~repo:repo_root [ "write-tree" ] in
  assert_equal ~msg:"closure commit is this candidate HEAD" head
    closure.commit;
  assert_equal ~msg:"closure tree is the staged candidate write-tree"
    staged_tree closure.tree

let test_review_closure_roots_must_be_self_contained _ =
  let closure = ensure_isolated_closure () in
  let tmp = Filename.get_temp_dir_name () in
  assert_bool "closure root lives under the process temp directory"
    (has_prefix tmp closure.root);
  assert_bool "closure bin is not a named sibling worktree"
    (not
       (List.exists
          (fun marker ->
            let rec search haystack =
              let n = String.length marker in
              let m = String.length haystack in
              m >= n
              && (String.sub haystack 0 n = marker
                 || search (String.sub haystack 1 (m - 1)))
            in
            search closure.bin)
          [
            "/cabol-family-named-bindings";
            "/cabol-postl4-integration";
            "/cabol-pascard/";
            "/cabol-adabasic/";
            "/cabol-karda/";
            "/cabol-cardalog/";
          ]))

let test_review_invalid_exit_must_be_exactly_two _ =
  assert_bool "exit 2 evidence_error is accepted"
    (Seam.invalid_exit_accepted (D2.Exited 2) D2.Evidence_error);
  assert_bool "exit 1 evidence_error is rejected"
    (not (Seam.invalid_exit_accepted (D2.Exited 1) D2.Evidence_error));
  assert_bool "exit 3 evidence_error is rejected"
    (not (Seam.invalid_exit_accepted (D2.Exited 3) D2.Evidence_error));
  assert_bool "exit 1 controlled_reject is rejected"
    (not (Seam.invalid_exit_accepted (D2.Exited 1) D2.Controlled_reject))

let reproduce_r4_pair ~bin ~jobs_a ~jobs_b loaded profile root =
  let destination_parent = Filename.concat root "published" in
  if not (Sys.file_exists destination_parent) then
    Unix.mkdir destination_parent 0o700;
  let workspace = Filename.concat root "generation" in
  reset_workspace workspace;
  let tag = Printf.sprintf "%d-%d" jobs_a jobs_b in
  let first, _, _ =
    publish_one_ok ~jobs:jobs_a ~bin
      ~generation_label:
        ("r4-char-a-" ^ Evidence.Route_profile_id.to_string profile ^ "-" ^ tag)
      ~workspace loaded profile destination_parent
      (leaf_of profile ("r4a-" ^ tag))
  in
  reset_workspace workspace;
  let second, _, _ =
    publish_one_ok ~jobs:jobs_b ~bin
      ~generation_label:
        ("r4-char-b-" ^ Evidence.Route_profile_id.to_string profile ^ "-" ^ tag)
      ~workspace loaded profile destination_parent
      (leaf_of profile ("r4b-" ^ tag))
  in
  (first, second)

let characterize_r4_route ~label profile_text jobs_pairs _ctxt =
  with_temp @@ fun root ->
  with_production_install_path @@ fun () ->
  let closure = ensure_isolated_closure () in
  let loaded = loaded_canonical_census () in
  let profile = profile_of profile_text in
  let reports =
    List.map
      (fun (jobs_a, jobs_b) ->
        let first, second =
          reproduce_r4_pair ~bin:closure.bin ~jobs_a ~jobs_b loaded profile
            root
        in
        let pair = Printf.sprintf "jobs A=%d B=%d" jobs_a jobs_b in
        match R5.seal first.publication_input second.publication_input with
        | Ok _ ->
            let facts =
              D3_input.Accepted.r4_facts first.publication_input
            in
            let sample =
              if Array.length facts = 0 then "no-r4"
              else
                dump_serialization "raw-flat"
                  (R4.Accepted.raw_flat facts.(0))
                ^ " ; "
                ^ dump_serialization "validated-flat"
                    (R4.Accepted.validated_flat facts.(0))
            in
            (true, pair ^ ": R5 sealed (" ^ sample ^ ")")
        | Error error ->
            let diffs = r2_diff first second @ r4_diff first second in
            ( false,
              String.concat "\n"
                ((pair ^ " R5 "
                 ^ R5.string_of_error_code (R5.error_code error)
                 ^ ": " ^ R5.error_message error)
                :: diffs) ))
      jobs_pairs
  in
  let any_mismatch = List.exists (fun (ok, _) -> not ok) reports in
  let body = String.concat "\n" (List.map snd reports) in
  if any_mismatch then
    assert_failure (label ^ " isolated R4 mismatch\n" ^ body)
  else
    Printf.printf "%s isolated serial/jobs=8 R4 sealed:\n%s\n%!" label body

let test_r4_identity_karda_fc00 =
  characterize_r4_route ~label:"karda.fc00.always-accept.compile"
    karda_fc00_profile_text [ (1, 8); (1, 1); (8, 8) ]

let cardalog_fc04_profile_text =
  Evidence.Family_production_registry.route_profile_id ~language_id:"cardalog"
    ~cell_id:"fc04" ~variant:"nft-mint-one-shot"

let test_r4_identity_cardalog_fc04 =
  characterize_r4_route ~label:"cardalog.fc04.nft-mint-one-shot.compile"
    cardalog_fc04_profile_text [ (1, 8); (1, 1); (8, 8) ]

let test_unknown_route_plan_is_rejected _ =
  with_temp @@ fun root ->
  let loaded = loaded_census () in
  let workspace = Filename.concat root "unknown" in
  Unix.mkdir workspace 0o700;
  match Runner.stage_route ~workspace loaded "karda.missing.compile" with
  | Ok _ -> assert_failure "unknown route must not stage"
  | Error error ->
      assert_equal ~printer:Fun.id "unknown-route-profile"
        (Runner.error_code error)

let test_vector_process_retention ~script ~expected ~status_prefix _ =
  with_temp @@ fun root ->
  let program = Filename.concat root "evaluator" in
  write ~mode:0o700 program ("#!/bin/sh\n" ^ script);
  let directory = Filename.concat root "observation" in
  let uplc_bytes = Bytes.of_string "(program 1.1.0 (con unit ()))\n" in
  let argument = "(con data (I 7))" in
  let actual = Seam.observe_vector ~retain_directory:directory
      ~pluc:program ~uplc_bytes ~argument () |> get_ok_seam in
  assert_equal expected actual;
  let json = Yojson.Safe.from_string
      (read_file (Filename.concat directory "observation.json")) in
  let open Yojson.Safe.Util in
  assert_equal (Sys.getcwd ()) (json |> member "cwd" |> to_string);
  let argv = json |> member "argv" |> to_list |> List.map to_string in
  (match argv with
   | [ executable; "--timeout"; "15"; "--arg"; observed_argument; input ] ->
       assert_equal program executable;
       assert_equal argument observed_argument;
       assert_bool "temporary input is cleaned after retention"
         (not (Sys.file_exists input))
   | _ -> assert_failure "retained exact evaluator argv is missing");
  assert_bool "status preserves success versus process failure"
    (has_prefix status_prefix (json |> member "status" |> to_string));
  assert_equal (Bytes.to_string uplc_bytes)
    (read_file (Filename.concat directory "input.uplc"));
  assert_equal "(con unit ())\n"
    (read_file (Filename.concat directory "stdout"));
  assert_equal "diagnostic\n"
    (read_file (Filename.concat directory "stderr"))

let test_vector_missing_process_retention _ =
  with_temp @@ fun root ->
  let directory = Filename.concat root "observation" in
  let actual = Seam.observe_vector ~retain_directory:directory
      ~pluc:(Filename.concat root "missing")
      ~uplc_bytes:(Bytes.of_string "retained input") ~argument:"argument" ()
      |> get_ok_seam in
  assert_equal Seam.Actual_tool_unavailable actual;
  let json = Yojson.Safe.from_string
      (read_file (Filename.concat directory "observation.json")) in
  let open Yojson.Safe.Util in
  assert_equal "failure:program-missing"
    (json |> member "status" |> to_string);
  assert_bool "failure message survives"
    (String.length (json |> member "message" |> to_string) > 0);
  List.iter (fun stream -> assert_equal ""
      (read_file (Filename.concat directory stream))) [ "stdout"; "stderr" ]

let test_private_candidate_core _ =
  with_temp @@ fun root ->
  with_production_install_path @@ fun () ->
  let module Candidate = Qualification_candidate_core in
  let closure = ensure_isolated_closure () in
  let loaded = loaded_canonical_census () in
  let route = List.find (fun route ->
      Runner.Route.route_profile_id route = karda_fc00_profile_text)
      (Runner.routes loaded) in
  let destination = Filename.concat root "published" in
  Unix.mkdir destination 0o700;
  let workspace = Filename.concat root "generation" in
  let compiler_path = installed_executable ~bin:closure.bin karda_fc00_profile in
  let compiler_sha256 = Option.get (Seam.executable_sha256 compiler_path) in
  let run label =
    reset_workspace workspace;
    let captured = ref None in
    let on_published execution = captured := Some execution in
    let result = publish_one_ok ~on_published ~jobs:1 ~bin:closure.bin
      ~generation_label:("qualification-core-" ^ label)
      ~workspace loaded karda_fc00_profile destination label in
    result, Option.get !captured
  in
  let (a, pub_a, _), generation_a = run "A" in
  let (b, pub_b, _), generation_b = run "B" in
  let pair = match R5.seal a.publication_input b.publication_input with
    | Ok value -> value | Error error -> assert_failure (R5.error_message error) in
  let execution_with generation_a generation_b = Qualification_execution.capture
      ~route ~reproducible:pair ~generation_a ~generation_b ~publication_a:pub_a
      ~publication_b:pub_b ~compiler_sha256 in
  let execution () = execution_with generation_a generation_b in
  assert_bool "generation A execution cannot be relabeled as B"
    (Result.is_error (execution_with generation_a generation_a));
  assert_bool "A/B execution swap is rejected"
    (Result.is_error (execution_with generation_b generation_a));
  let (c, _, _), generation_c = run "other-A" in
  let (d, _, _), generation_d = run "other-B" in
  assert_bool "other successful pair seals independently"
    (Result.is_ok (R5.seal c.publication_input d.publication_input));
  assert_bool "another pair's execution is rejected"
    (Result.is_error (execution_with generation_c generation_d));
  assert_bool "changed expected compiler identity is rejected"
    (Result.is_error (Qualification_execution.capture ~route ~reproducible:pair
       ~generation_a ~generation_b ~publication_a:pub_a ~publication_b:pub_b
       ~compiler_sha256:(String.make 64 '0')));
  let directory_a = Qualification_execution.generation_directory generation_a in
  let process = match execution () with
    | Ok value -> value | Error error -> assert_failure error in
  let repeated = match execution () with
    | Ok value -> value | Error error -> assert_failure error in
  assert_equal (Qualification_execution.json process |> Candidate.encode)
    (Qualification_execution.json repeated |> Candidate.encode);
  assert_equal (Qualification_execution.files process) (Qualification_execution.files repeated);
  let vector_directory = Sys.readdir directory_a |> Array.to_list
    |> List.find (fun name -> name <> "0" && name <> "1") in
  List.iter (fun leaf ->
      let path = Filename.concat (Filename.concat directory_a vector_directory) leaf in
      let original = read_file path in
      Fun.protect ~finally:(fun () -> write path original) (fun () ->
          write path (original ^ " ");
          assert_bool ("changed retained " ^ leaf ^ " is rejected")
            (Result.is_error (execution ()))))
    ["stdout"; "stderr"; "input.uplc"; "observation.json"];
  let capture route publication_b = Candidate.capture ~census:loaded ~route ~reproducible:pair
      ~publication_a:pub_a ~publication_b in
  let first = match capture route pub_b with
    | Ok value -> value | Error error -> assert_failure error in
  let second = match capture route pub_b with
    | Ok value -> value | Error error -> assert_failure error in
  assert_equal ~msg:"same accepted inputs produce identical canonical bytes"
    (Candidate.row first |> Candidate.encode)
    (Candidate.row second |> Candidate.encode);
  assert_equal ~msg:"same accepted inputs retain identical payload bytes"
    (Candidate.payloads first) (Candidate.payloads second);
  let component = Filename.concat root "UNACCEPTED-component" in
  Unix.mkdir component 0o700;
  let component_files = Candidate.payloads first @ Qualification_execution.files process @
      ["core-row.json", Bytes.of_string (Candidate.encode (Candidate.row first));
       "core-provenance.json", Bytes.of_string (Candidate.encode (Candidate.provenance first));
       "execution.json", Bytes.of_string (Candidate.encode (Qualification_execution.json process))] in
  List.iter (fun (name, bytes) ->
      let channel = open_out_gen [Open_wronly; Open_creat; Open_excl; Open_binary] 0o600
          (Filename.concat component name) in
      Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () -> output_bytes channel bytes)) component_files;
  write (Filename.concat component "UNACCEPTED.json") (Candidate.encode (`Assoc [
      "schema", `String "cabol.family.qualification-component/1";
      "status", `String "UNACCEPTED";
      "files", `List (List.sort compare component_files |> List.map (fun (name, bytes) ->
          Candidate.file_descriptor name bytes))]));
  Printf.printf "UNACCEPTED selected component: %s\n%!" component;
  let module Bundle = Qualification_candidate_bundle in
  let candidate_parent = Filename.concat root "candidates" in
  Unix.mkdir candidate_parent 0o700;
  let start leaf = Bundle.start ~repo_root ~parent:(Unix.realpath candidate_parent)
      ~destination_leaf:leaf ~routes:(Runner.routes loaded)
      ~inputs:(`Assoc []) ~provenance:(`Assoc []) in
  let rejects thunk = try thunk (); false with Bundle.Rejected _ -> true in
  let staged = start "candidate" in
  Fun.protect ~finally:(fun () -> Bundle.abort staged) (fun () ->
      Bundle.add staged ~route ~execution:process first;
      assert_bool "duplicate route is rejected"
        (rejects (fun () -> Bundle.add staged ~route ~execution:process first));
      assert_bool "partial candidate cannot become visible"
        (rejects (fun () -> ignore (Bundle.finish staged)));
      assert_bool "no visible partial candidate"
        (not (Sys.file_exists (Filename.concat candidate_parent "candidate"))));
  assert_equal [] (Sys.readdir candidate_parent |> Array.to_list);
  let sentinel = Filename.concat candidate_parent "existing" in
  write sentinel "preserved";
  assert_bool "existing destination is rejected"
    (rejects (fun () -> ignore (start "existing")));
  assert_equal "preserved" (read_file sentinel);
  assert_bool "destination traversal is rejected"
    (rejects (fun () -> ignore (start "../escape")));
  let alias = Filename.concat root "candidate-alias" in
  Unix.symlink candidate_parent alias;
  assert_bool "symlink parent is rejected" (rejects (fun () ->
      ignore (Bundle.start ~repo_root ~parent:alias ~destination_leaf:"alias"
        ~routes:(Runner.routes loaded) ~inputs:(`Assoc []) ~provenance:(`Assoc []))));
  let fields = Candidate.row first |> Yojson.Safe.Util.to_assoc in
  assert_bool "no fabricated acceptance collection" (not (List.mem_assoc "accepted" fields));
  let core = List.assoc "l4_core" fields |> Yojson.Safe.to_string
    |> Yojson.Basic.from_string in
  assert_bool "closed public L4 core parses" (Result.is_ok (Evidence.L4_facts_v1.of_json core));
  let enriched = match core with
    | `Assoc fields -> `Assoc (("publication_provenance", `String "exact_public_route_v1") :: fields)
    | _ -> assert_failure "core must be an object" in
  assert_bool "public parser continues rejecting private provenance extension"
    (Result.is_error (Evidence.L4_facts_v1.of_json enriched));
  assert_bool "publication cannot substitute for other pair member"
    (Result.is_error (capture route pub_a));
  let wrong_route = List.find (fun route ->
      Runner.Route.route_profile_id route = pascard_fc00_profile_text)
      (Runner.routes loaded) in
  assert_bool "wrong manifest route is rejected" (Result.is_error (capture wrong_route pub_b));
  let changed_source = { route.Runner.route_compile_source with
      source_bytes = Bytes.of_string "changed source" } in
  let wrong_source = { route with Runner.route_compile_source = changed_source } in
  assert_bool "wrong manifest source is rejected" (Result.is_error (capture wrong_source pub_b));
  List.iter (fun source ->
      let route = { route with Runner.route_compile_source = source } in
      assert_bool "changed source identity metadata is rejected"
        (Result.is_error (capture route pub_b)))
    [{route.Runner.route_compile_source with source_role = "claim-support"};
     {route.Runner.route_compile_source with source_path = "borrowed/main.karda"};
     {route.Runner.route_compile_source with source_id = "borrowed"}];
  let receipt_path = D3.Publication.receipt_path pub_b in
  let bytes = read_file receipt_path in
  Fun.protect ~finally:(fun () -> write receipt_path bytes) (fun () ->
      write receipt_path (bytes ^ " ");
      assert_bool "changed publication receipt is rejected" (Result.is_error (capture route pub_b)))

let test_private_candidate_finalization _ =
  with_temp @@ fun root ->
  let module Bundle = Qualification_candidate_bundle in
  let parent = Filename.concat root "writer" in
  Unix.mkdir parent 0o700;
  let parent = Unix.realpath parent in
  let sentinel = Filename.concat parent "sentinel" in
  write sentinel "unrelated user bytes";
  let routes = Runner.routes (loaded_canonical_census ()) in
  let publish ?failure leaf = Bundle.For_test.publish_fixture ?failure
      ~repo_root ~parent ~destination_leaf:leaf ~routes () in
  let good = publish "good" in
  assert_equal Bundle.Confirmed good.durability;
  let uncertain = publish ~failure:Bundle.For_test.Parent_sync "uncertain" in
  let outcome (value : Bundle.publication) = `Assoc [
      "candidate_sha256", `String value.candidate_sha256;
      "durability", (match value.durability with
        | Bundle.Confirmed -> `String "confirmed"
        | Bundle.Uncertain reason -> `Assoc ["uncertain", `String reason])] in
  write_json (Filename.concat root "writer-outcomes.json")
    (`Assoc ["status", `String "TEST-ONLY-NOT-EVIDENCE";
             "confirmed", outcome good; "uncertain", outcome uncertain]);
  assert_bool "published uncertainty is a retained explicit outcome"
    (match uncertain.durability with Bundle.Uncertain reason -> reason <> "" | _ -> false);
  List.iter (fun leaf ->
      let directory = Filename.concat parent leaf in
      assert_equal ["candidate.json"; "completion.json"; "provenance.json"]
        (Sys.readdir directory |> Array.to_list |> List.sort compare);
      let completion = read_file (Filename.concat directory "completion.json")
        |> Yojson.Safe.from_string in
      assert_equal (`String "not-asserted; consume publisher outcome")
        (Yojson.Safe.Util.member "publication_durability" completion);
      assert_equal (`String "TEST-ONLY-NOT-EVIDENCE")
        (read_file (Filename.concat directory "candidate.json")
         |> Yojson.Safe.from_string |> Yojson.Safe.Util.member "status")) ["good"; "uncertain"];
  assert_equal good.candidate_sha256 uncertain.candidate_sha256;
  List.iter (fun name -> assert_equal
      (read_file (Filename.concat (Filename.concat parent "good") name))
      (read_file (Filename.concat (Filename.concat parent "uncertain") name)))
    ["candidate.json"; "provenance.json"; "completion.json"];
  List.iter (fun failure ->
      assert_bool "late prepublication failure is reported"
        (try ignore (publish ~failure "late"); false with Bundle.Rejected _ -> true);
      assert_equal ["good"; "sentinel"; "uncertain"]
        (Sys.readdir parent |> Array.to_list |> List.sort compare))
    [Bundle.For_test.After_candidate; Bundle.For_test.After_provenance];
  assert_equal "unrelated user bytes" (read_file sentinel);
  let identities = List.map (fun name -> name, "neutral-identity-" ^ name)
      ["adabasic"; "cardalog"; "karda"; "pascard"] in
  List.iter (fun route ->
      assert_equal ("neutral-identity-" ^ Runner.Route.language_id route)
        (Qualification_producer.For_test.compiler_identity ~route identities)) routes;
  let publish_outcome ?failure leaf = Qualification_producer.For_test.publish_fixture ?failure
      ~repo_root ~parent ~destination_leaf:leaf ~routes () in
  publish_outcome "producer-confirmed";
  assert_bool "producer reports published uncertainty as caller failure"
    (try publish_outcome ~failure:Bundle.For_test.Parent_sync "producer-uncertain"; false
     with Invalid_argument reason ->
       String.starts_with ~prefix:"qualification producer: published with durability uncertainty" reason);
  List.iter (fun (leaf, state) ->
      let outcome = read_file (Filename.concat parent (leaf ^ ".publisher.json")) |> Yojson.Safe.from_string in
      let open Yojson.Safe.Util in
      assert_equal (`String "UNACCEPTED") (member "status" outcome);
      assert_equal (`String "published") (member "outcome" outcome);
      assert_equal (`String state) (member "state" (member "durability" outcome));
      let reason = member "reason" (member "durability" outcome) in
      if state = "confirmed" then assert_equal `Null reason
      else assert_bool "actual uncertainty reason retained" (String.length (to_string reason) > 0);
      let directory = Filename.concat parent leaf in
      assert_equal (member "candidate_sha256" outcome)
        (`String (Cabol_common.Sha256.hex_string (read_file (Filename.concat directory "candidate.json"))));
      assert_equal (member "provenance_sha256" outcome)
        (`String (Cabol_common.Sha256.hex_string (read_file (Filename.concat directory "provenance.json")))))
    ["producer-confirmed", "confirmed"; "producer-uncertain", "uncertain"];
  List.iter (fun file -> assert_equal
      (read_file (Filename.concat parent ("producer-confirmed/" ^ file)))
      (read_file (Filename.concat parent ("producer-uncertain/" ^ file))))
    ["candidate.json"; "provenance.json"; "completion.json"];
  assert_equal "unrelated user bytes" (read_file sentinel);
  let before = Sys.readdir parent |> Array.to_list |> List.sort compare in
  let abort ?publication_failure ~publish ~fail_report leaf =
    Qualification_producer.For_test.abort_fixture ?publication_failure ~publish ~fail_report
      ~repo_root ~parent ~destination_leaf:leaf ~routes () in
  abort ~publish:false ~fail_report:false "abort-reported";
  assert_bool "failed report remains caller failure"
    (try abort ~publish:false ~fail_report:true "abort-report-failed"; false
     with Invalid_argument reason -> String.ends_with ~suffix:"injected failure-report write failure" reason);
  let expected = List.sort compare ("abort-reported.publisher.json" :: "abort-report-failed.publisher.json" :: before) in
  assert_equal ~msg:"report write failure must not skip owned staging cleanup" expected
    (Sys.readdir parent |> Array.to_list |> List.sort compare);
  List.iter (fun (leaf, state) ->
      let outcome = read_file (Filename.concat parent (leaf ^ ".publisher.json")) |> Yojson.Safe.from_string in
      assert_equal (`String state) (Yojson.Safe.Util.member "status" outcome))
    ["abort-reported", "FAILED-INCOMPLETE"; "abort-report-failed", "RUNNING-UNACCEPTED"];
  abort ~publish:true ~fail_report:true "abort-published";
  abort ~publication_failure:Bundle.For_test.Parent_sync ~publish:true ~fail_report:true "abort-uncertain";
  List.iter (fun (leaf, state) ->
      let outcome = read_file (Filename.concat parent (leaf ^ ".publisher.json")) |> Yojson.Safe.from_string in
      assert_equal (`String state) (Yojson.Safe.Util.member "state" (Yojson.Safe.Util.member "durability" outcome));
      List.iter (fun file -> assert_equal (read_file (Filename.concat parent ("producer-confirmed/" ^ file)))
          (read_file (Filename.concat parent (leaf ^ "/" ^ file))))
        ["candidate.json"; "provenance.json"; "completion.json"])
    ["abort-published", "confirmed"; "abort-uncertain", "uncertain"];
  assert_equal "unrelated user bytes" (read_file sentinel)

let suite =
  "live-d123-composition"
  >::: [
         "inventory still stages eighty cases"
         >:: test_inventory_still_stages_eighty_cases;
         "route plans cover census exactly once"
         >:: test_route_plans_cover_census_exactly_once;
         "unknown route plan is rejected" >:: test_unknown_route_plan_is_rejected;
         "karda invalid oracle is route-specific"
         >:: test_karda_invalid_oracle_is_route_specific;
         "adabasic invalid oracle is unsupported-char"
         >:: test_adabasic_invalid_oracle_is_unsupported_char;
         "canonical source-shape invalid diagnostics"
         >:: test_canonical_source_shape_invalid_diagnostics;
         "worktree provenance accepts descendant and rejects missing"
         >:: test_worktree_provenance_accepts_descendant_rejects_missing;
         "review ignored install executables are unproven"
         >:: test_review_ignored_install_executables_are_unproven;
         "review canonical census must be exact"
         >:: test_review_canonical_census_must_be_exact;
         "review source pin must be exact head"
         >:: test_review_source_pin_must_be_exact_head;
         "review closure roots must be self-contained"
         >:: test_review_closure_roots_must_be_self_contained;
         "review invalid exit must be exactly two"
         >:: test_review_invalid_exit_must_be_exactly_two;
         "r4 identity karda fc00" >:: test_r4_identity_karda_fc00;
         "r4 identity cardalog fc04" >:: test_r4_identity_cardalog_fc04;
         "all forty profiles two generations"
         >:: test_all_forty_profiles_two_generations;
         "protocol fake is rejected" >:: test_protocol_fake_is_rejected;
         "wrong profile identity" >:: test_wrong_profile_identity;
         "wrong executable identity" >:: test_wrong_executable_identity;
         "borrowed artifact" >:: test_borrowed_artifact;
         "missing empty stub outputs" >:: test_missing_empty_stub_outputs;
         "source path mismatch" >:: test_source_path_and_digest;
         "source byte rejected at publish" >:: test_source_byte_rejected_at_publish;
         "diagnostic mutants" >:: test_diagnostic_mutants;
         "retained byte and tool mutants" >:: test_retained_byte_and_tool_mutants;
         "outcome and vector set mutants" >:: test_outcome_and_vector_set_mutants;
         "duplicated generation R5" >:: test_duplicated_generation_r5;
         "publication collision and receipt"
         >:: test_publication_collision_and_receipt;
         "candidate install receipt is retained"
         >:: (fun _ ->
           ignore (ensure_isolated_closure ());
           assert_bool "candidate install receipt exists"
             (Sys.file_exists candidate_tree_receipt_path));
         "forty publication and R5 roots are retained"
         >:: (fun _ ->
           assert_bool "persistent D123 root file exists"
             (Sys.file_exists evidence_roots_path));
         "vector success retains exact process evidence"
         >:: test_vector_process_retention
           ~script:"printf '(con unit ())\\n'; printf 'diagnostic\\n' >&2; exit 0\n"
           ~expected:Seam.Actual_accept ~status_prefix:"exit:0";
         "vector signal retains evidence without becoming rejection"
         >:: test_vector_process_retention
           ~script:"printf '(con unit ())\\n'; printf 'diagnostic\\n' >&2; kill -TERM $$\n"
           ~expected:Seam.Actual_execution_error ~status_prefix:"signal:";
         "vector missing program retains failure evidence"
         >:: test_vector_missing_process_retention;
         "private candidate exports exact accepted pair"
         >:: test_private_candidate_core;
         "private candidate finalization outcomes" >:: test_private_candidate_finalization;
         "pascard invalid oracle is ep-e001"
         >:: test_pascard_invalid_oracle_is_ep_e001;
       ]

let () =
  if Array.to_list Sys.argv = [Sys.argv.(0); "--describe-qualification-closure"] then (
    let closure = ensure_isolated_closure () in
    Printf.printf "%s%!" (Qualification_candidate_core.encode (`Assoc [
        "schema", `String "cabol.family.qualification-closure/1";
        "status", `String "UNACCEPTED";
        "directory", `String (Unix.realpath closure.root);
        "commit", `String closure.commit; "tree", `String closure.tree;
        "executables", `List (List.sort compare closure.executable_sha256 |> List.map (fun (name, digest) ->
            `Assoc ["name", `String name; "sha256", `String digest]))])))
  else run_test_tt_main suite
