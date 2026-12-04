(** Exclusive temporary output for unaccepted qualification candidates.
    Completed output requires all forty manifest routes. *)
module Core = Qualification_candidate_core
module Runner = L4_public_route_runner
module Os = Cabol_common.Secure_os

exception Rejected of string
let require value reason = if not value then raise (Rejected reason)
let get = function Ok value -> value | Error error -> raise (Rejected (Os.error_message error))
let inside parent path = path = parent ||
  (String.length path > String.length parent &&
   String.sub path 0 (String.length parent + 1) = parent ^ "/")
let leaf value = value <> "" && value <> "." && value <> ".." &&
  Filename.basename value = value && not (String.contains value '\000')

type t = {
  parent : Unix.file_descr;
  directory : Unix.file_descr;
  staging_leaf : string;
  destination_leaf : string;
  expected : string list;
  inputs : Yojson.Safe.t;
  producing_provenance : Yojson.Safe.t;
  mutable files : string list;
  mutable rows : (string * Yojson.Safe.t) list;
  mutable provenance : Yojson.Safe.t list;
  mutable closed : bool;
}

let route_key route = String.concat "/" [Runner.Route.policy route;
    Runner.Route.language route; Runner.Route.variant route]

let start ~repo_root ~parent ~destination_leaf ~routes ~inputs ~provenance =
  require (leaf destination_leaf) "destination must be one new leaf";
  let parent_real = Unix.realpath parent in
  require (parent = parent_real) "temporary parent must be canonical";
  let temporary_roots = List.map Unix.realpath
      [Filename.get_temp_dir_name (); "/tmp"] in
  require (List.exists (fun root -> inside root parent) temporary_roots)
    "destination is outside permitted temporary areas";
  require (not (inside (Unix.realpath repo_root) parent))
    "destination is inside the repository";
  let rec no_repository directory =
    require (not (Sys.file_exists (Filename.concat directory ".git")) &&
             not (Sys.file_exists (Filename.concat directory "dune-project")) &&
             not (Sys.file_exists (Filename.concat directory "receipt.json")))
      "destination is inside a checkout or publication";
    let previous = Filename.dirname directory in
    if previous <> directory then no_repository previous
  in
  no_repository parent;
  let expected = List.map route_key routes |> List.sort String.compare in
  require (List.length expected = 40 && List.length (List.sort_uniq String.compare expected) = 40)
    "candidate requires exactly forty distinct routes";
  let parent_fd = get (Os.open_directory_nofollow parent) in
  try
    let info = get (Os.descriptor_info parent_fd) in
    require (info.kind = Os.Directory && info.uid = Unix.geteuid () && info.mode land 0o777 = 0o700)
      "temporary parent must be owner-held 0700";
    require (not (get (Os.entry_exists_at parent_fd destination_leaf)))
      "destination already exists";
    let rec reserve attempts =
      require (attempts > 0) "cannot allocate exclusive staging directory";
      let name = Printf.sprintf ".qualification-%d-%08x" (Unix.getpid ()) (Random.bits ()) in
      match Os.mkdirat parent_fd name 0o700 with
      | Ok () -> name
      | Error (Os.System_error {cause = Unix.EEXIST; _}) -> reserve (attempts - 1)
      | Error error -> raise (Rejected (Os.error_message error))
    in
    let staging_leaf = reserve 32 in
    let directory = try get (Os.open_directory_at_nofollow parent_fd staging_leaf)
      with error -> ignore (Os.unlinkat parent_fd staging_leaf ~directory:true); raise error in
    {parent = parent_fd; directory; staging_leaf; destination_leaf; expected;
     inputs; producing_provenance = provenance; files = []; rows = [];
     provenance = []; closed = false}
  with error -> ignore (Os.close parent_fd); raise error

let write t name bytes =
  require (not t.closed && leaf name && not (List.mem name t.files))
    "invalid or duplicate candidate file";
  let fd = get (Os.open_exclusive_regular_at t.directory name 0o600) in
  t.files <- name :: t.files;
  Fun.protect ~finally:(fun () -> ignore (Os.close fd)) (fun () ->
      let rec loop offset =
        if offset < Bytes.length bytes then (
          let written = Unix.write fd bytes offset (Bytes.length bytes - offset) in
          require (written > 0) "candidate write made no progress";
          loop (offset + written))
      in
      loop 0;
      get (Os.fsync fd))

let add_inputs t payloads =
  require (t.rows = [] && t.files = []) "inputs must be copied once before route evidence";
  List.iter (fun (name, bytes) -> write t name bytes) payloads

let add t ~route ~execution candidate =
  let key = route_key route in
  require (List.mem key t.expected && not (List.mem_assoc key t.rows))
    "unexpected or duplicate candidate route";
  let expected_route = `List (String.split_on_char '/' key |> List.map (fun value -> `String value)) in
  require (Yojson.Safe.Util.member "route" (Core.row candidate) = expected_route)
    "candidate route binding mismatch";
  let process = Qualification_execution.json execution in
  let member = Yojson.Safe.Util.member in
  require (member "route_profile_id" process =
           member "id" (member "profile" (Core.row candidate)))
    "execution route differs from typed candidate";
  List.iter (fun key -> require (member key process =
      member key (member "l4_core" (Core.row candidate)))
      "execution accepted roots differ from typed candidate")
    ["publication_input_root"; "reproducibility_root"];
  List.iter (fun (label, generation) ->
      require (member "publication_directory" (member label process) =
               member "directory" (member generation (Core.provenance candidate)))
        "execution publication invocation differs from typed candidate")
    ["A", "generation_a"; "B", "generation_b"];
  List.iter (fun (name, bytes) -> write t name bytes) (Core.payloads candidate @ Qualification_execution.files execution);
  t.rows <- (key, Core.row candidate) :: t.rows;
  t.provenance <- `Assoc ["typed_publication", Core.provenance candidate;
                         "execution", Qualification_execution.json execution] :: t.provenance

let abort t =
  if not t.closed then (
    let errors = ref [] in
    List.iter (fun name -> match Os.unlinkat t.directory name ~directory:false with
      | Ok () -> () | Error error -> errors := Os.error_message error :: !errors) t.files;
    ignore (Os.close t.directory);
    (match Os.unlinkat t.parent t.staging_leaf ~directory:true with
     | Ok () -> () | Error error -> errors := Os.error_message error :: !errors);
    ignore (Os.close t.parent);
    t.closed <- true;
    if !errors <> [] then raise (Rejected ("incomplete candidate cleanup: " ^ String.concat "; " !errors)))

type durability = Confirmed | Uncertain of string
type publication = { candidate_sha256 : string; durability : durability }
type injected_failure = After_candidate | After_provenance | Parent_sync

(* Both real output and visibly non-evidence writer fixtures use this I/O
   transaction. Only finish below admits complete real route rows. *)
let finalize ?failure t candidate =
  let inject phase = if failure = Some phase then
      raise (Rejected "injected private candidate write failure") in
  let bytes = Core.encode candidate |> Bytes.of_string in
  let candidate_sha256 = Cabol_common.Sha256.hex_bytes bytes in
  write t "candidate.json" bytes;
  inject After_candidate;
  let provenance = Core.encode (`Assoc [
      "schema", `String "cabol.family.qualification-provenance/1";
      "status", `String "UNSIGNED-UNACCEPTED";
      "candidate_sha256", `String candidate_sha256;
      "producer", t.producing_provenance;
      "routes", `List (List.rev t.provenance)]) |> Bytes.of_string in
  write t "provenance.json" provenance;
  inject After_provenance;
  let manifest = List.sort String.compare t.files |> List.map (fun name ->
      let fd = get (Os.open_regular_at_nofollow t.directory name) in
      let channel = Unix.in_channel_of_descr fd in
      let bytes = Fun.protect ~finally:(fun () -> close_in_noerr channel)
          (fun () -> In_channel.input_all channel |> Bytes.of_string) in
      Core.file_descriptor name bytes) in
  write t "completion.json" (Core.encode (`Assoc [
      "schema", `String "cabol.family.qualification-completion/1";
      "status", `String "UNACCEPTED";
      "publication_durability", `String "not-asserted; consume publisher outcome";
      "files", `List manifest]) |> Bytes.of_string);
  get (Os.fsync t.directory);
  get (Os.rename_noreplace_at t.parent t.staging_leaf t.parent t.destination_leaf);
  t.closed <- true;
  ignore (Os.close t.directory);
  let sync = if failure = Some Parent_sync then
      Error (Os.Unexpected_error {operation = "fsync"; detail = "injected parent sync failure"})
    else Os.fsync t.parent in
  ignore (Os.close t.parent);
  let durability = match sync with
    | Ok () -> Confirmed
    | Error error -> Uncertain (Os.error_message error) in
  {candidate_sha256; durability}

let finish t =
  require (not t.closed) "candidate is already closed";
  let rows = List.sort (fun (a, _) (b, _) -> String.compare a b) t.rows in
  require (List.map fst rows = t.expected) "candidate route set incomplete";
  finalize t (`Assoc ["schema", `String "cabol.family.qualification-candidate/1";
      "status", `String "UNACCEPTED"; "inputs", t.inputs;
      "routes", `List (List.map snd rows)])

module For_test = struct
  type failure = injected_failure = After_candidate | After_provenance | Parent_sync
  let finish_fixture ?failure t =
    finalize ?failure t (`Assoc ["schema", `String "cabol.family.writer-fixture/1";
        "status", `String "TEST-ONLY-NOT-EVIDENCE"])
  let publish_fixture ?failure ~repo_root ~parent ~destination_leaf ~routes () =
    let fixture = `Assoc ["schema", `String "cabol.family.writer-fixture/1";
        "status", `String "TEST-ONLY-NOT-EVIDENCE"] in
    let t = start ~repo_root ~parent ~destination_leaf ~routes
        ~inputs:fixture ~provenance:fixture in
    Fun.protect ~finally:(fun () -> abort t) (fun () -> finalize ?failure t fixture)
end
