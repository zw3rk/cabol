module Inputs = Qualification_candidate_inputs
module Bundle = Qualification_candidate_bundle
module Core = Qualification_candidate_core
module Execution = Qualification_execution
module Runner = L4_public_route_runner
module Os = Cabol_common.Secure_os
let fail reason = invalid_arg ("qualification producer: " ^ reason)
let require condition reason = if not condition then fail reason
let get = function Ok value -> value | Error reason -> fail reason
let os = function Ok value -> value | Error error -> fail (Os.error_message error)
let str value = `String value
let sha = Cabol_common.Sha256.hex_string
let read path = In_channel.with_open_bin path In_channel.input_all

type output = { bundle : Bundle.t; destination : string; publisher : Unix.file_descr;
                mutable published : bool; mutable closed : bool }
type t = { inputs : Inputs.t; census : Runner.t; executables : (string * string) list;
           outputs : output list; mutable closed : bool }

let write_outcome publisher value =
  let bytes = Core.encode value |> Bytes.of_string in
  ignore (Unix.lseek publisher 0 Unix.SEEK_SET);
  let rec loop offset =
    if offset < Bytes.length bytes then (
      let count = Unix.write publisher bytes offset (Bytes.length bytes - offset) in
      require (count > 0) "publisher write made no progress";
      loop (offset + count)) in
  loop 0;
  Unix.ftruncate publisher (Bytes.length bytes);
  os (Os.fsync publisher)
let initial_outcome status fields = `Assoc
    (["schema", str "cabol.family.qualification-publisher/1"; "status", str status] @ fields)
let close (output : output) =
  if not output.closed then (ignore (Os.close output.publisher); output.closed <- true)
let abort_output ?(report = write_outcome) (output : output) =
  if not output.closed then
    Fun.protect ~finally:(fun () -> close output) (fun () ->
        if not output.published then (
          (* Reporting and cleanup are separate obligations. A failed report
             leaves an explicitly incomplete record and must not skip cleanup.
             Preserve both diagnostics if both obligations fail. *)
          let attempt action = try action (); None with error -> Some error in
          let reporting = attempt (fun () -> report output.publisher (initial_outcome "FAILED-INCOMPLETE"
              ["error", str "owner terminated before publication completed"])) in
          let cleanup = attempt (fun () -> Bundle.abort output.bundle) in
          match reporting, cleanup with
          | None, None -> ()
          | Some error, None | None, Some error -> raise error
          | Some reporting, Some cleanup -> fail (Printf.sprintf "failure reporting: %s; staging cleanup: %s"
              (Printexc.to_string reporting) (Printexc.to_string cleanup))))
let abort t =
  if not t.closed then (
    t.closed <- true;
    let errors = List.filter_map (fun output ->
        try abort_output output; None with error -> Some (Printexc.to_string error)) t.outputs in
    if errors <> [] then fail (String.concat "; " errors))

let from_environment ~repo_root ~closure_root ~commit ~tree ~executables ~census =
  let names = ["CABOL_FAMILY_CANDIDATE_PARENT"; "CABOL_FAMILY_CANDIDATE_LEAF";
      "CABOL_FAMILY_SOURCE_OBSERVATIONS_DIRECTORY"; "CABOL_FAMILY_DOCUMENT_PREVIEW_DIRECTORY";
      "CABOL_FAMILY_FROZEN_PREVIEW_DIRECTORY"] in
  let values = List.map Sys.getenv_opt names in
  let second = Sys.getenv_opt "CABOL_FAMILY_CANDIDATE_SECOND_LEAF" in
  if List.for_all Option.is_none values && Option.is_none second then None
  else (
    require (List.for_all Option.is_some values) "all five export input variables are required";
    require (Sys.getenv_opt "CABOL_D123_KEEP_OUTPUTS" = Some "1") "export must retain original D3/execution evidence";
    let parent, leaf, source_directory, preview_directory, frozen_directory =
      match List.map Option.get values with [a;b;c;d;e] -> a,b,c,d,e | _ -> assert false in
    let leaves = leaf :: Option.to_list second in
    require (List.length leaves = List.length (List.sort_uniq compare leaves)) "duplicate candidate destinations";
    let inputs = Inputs.capture ~repo_root ~closure_root ~commit ~tree ~executables
        ~source_directory ~preview_directory ~frozen_directory in
    let opened = ref [] in
    try
      List.iter (fun destination_leaf ->
          let bundle = Bundle.start ~repo_root ~parent ~destination_leaf ~routes:(Runner.routes census)
              ~inputs:(Inputs.json inputs) ~provenance:(Inputs.provenance inputs) in
          let publisher = try
              let fd = os (Os.open_directory_nofollow parent) in
              Fun.protect ~finally:(fun () -> ignore (Os.close fd)) (fun () ->
                  os (Os.open_exclusive_regular_at fd (destination_leaf ^ ".publisher.json") 0o600))
            with error -> Bundle.abort bundle; raise error in
          let output = {bundle; destination = Filename.concat parent destination_leaf;
                        publisher; published = false; closed = false} in
          opened := output :: !opened;
          write_outcome output.publisher (initial_outcome "RUNNING-UNACCEPTED" []);
          Bundle.add_inputs bundle (Inputs.payloads inputs)) leaves;
      Some {inputs; census; executables; outputs = List.rev !opened; closed = false}
    with error ->
      List.iter (fun output -> try abort_output output with cleanup ->
          Printf.eprintf "qualification incomplete cleanup: %s\n%!" (Printexc.to_string cleanup)) !opened;
      raise error)

let compiler_identity ~route executables = List.assoc (Runner.Route.language_id route) executables

let add t ~route ~reproducible ~publication_a ~publication_b ~generation_a ~generation_b =
  require (not t.closed) "closed producer";
  let candidate = Core.capture ~census:t.census ~route ~reproducible ~publication_a ~publication_b |> get in
  Inputs.bind_candidate t.inputs candidate;
  let compiler_sha256 = compiler_identity ~route t.executables in
  let execution = Execution.capture ~route ~reproducible ~publication_a ~publication_b
      ~generation_a ~generation_b ~compiler_sha256 |> get in
  List.iter (fun output -> Bundle.add output.bundle ~route ~execution candidate) t.outputs

let record_publication ~destination ~publisher (result : Bundle.publication) =
  let provenance_sha256 = sha (read (Filename.concat destination "provenance.json")) in
  let durability = match result.durability with
    | Bundle.Confirmed -> `Assoc ["state", str "confirmed"; "reason", `Null]
    | Bundle.Uncertain reason -> `Assoc ["state", str "uncertain"; "reason", str reason] in
  let outcome = initial_outcome "UNACCEPTED"
      ["candidate_sha256", str result.candidate_sha256; "provenance_sha256", str provenance_sha256;
       "outcome", str "published"; "durability", durability] in
  (* A failed outcome write is an explicit caller failure. Published evidence
     survives; the caller never converts uncertainty to ordinary success. *)
  Printf.printf "qualification publisher %s: %s%!" destination (Core.encode outcome);
  write_outcome publisher outcome;
  result.candidate_sha256, provenance_sha256, result.durability

let require_confirmed = function
  | Bundle.Confirmed -> ()
  | Bundle.Uncertain reason -> fail ("published with durability uncertainty; evidence retained: " ^ reason)

let finish t =
  require (not t.closed) "closed producer";
  Inputs.verify t.inputs;
  let identities = List.map (fun output ->
      let result = Bundle.finish output.bundle in
      output.published <- true;
      let identity = record_publication ~destination:output.destination ~publisher:output.publisher result in
      close output;
      identity) t.outputs in
  t.closed <- true;
  let pairs = List.map (fun (a,b,_) -> a,b) identities |> List.sort_uniq compare in
  require (List.length pairs = 1) "same held inputs produced different candidate/provenance bytes";
  List.iter (fun (_,_,durability) -> require_confirmed durability) identities

module For_test = struct
  let compiler_identity = compiler_identity
  let abort_fixture ?publication_failure ~publish ~fail_report ~repo_root ~parent ~destination_leaf ~routes () =
    let fixture = `Assoc ["schema", str "cabol.family.writer-fixture/1";
                         "status", str "TEST-ONLY-NOT-EVIDENCE"] in
    let bundle = Bundle.start ~repo_root ~parent ~destination_leaf ~routes ~inputs:fixture ~provenance:fixture in
    if not publish then Bundle.add_inputs bundle
        ["test-only-partial-staging", Bytes.of_string "owned non-evidence bytes before failure"];
    let descriptor = os (Os.open_directory_nofollow parent) in
    let publisher = Fun.protect ~finally:(fun () -> ignore (Os.close descriptor)) (fun () ->
        os (Os.open_exclusive_regular_at descriptor (destination_leaf ^ ".publisher.json") 0o600)) in
    let output = {bundle; destination = Filename.concat parent destination_leaf;
                  publisher; published = false; closed = false} in
    write_outcome publisher (initial_outcome "RUNNING-UNACCEPTED" []);
    if publish then (
      let result = Bundle.For_test.finish_fixture ?failure:publication_failure bundle in
      output.published <- true;
      ignore (record_publication ~destination:output.destination ~publisher result));
    let report descriptor value =
      if fail_report then fail "injected failure-report write failure"
      else write_outcome descriptor value in
    abort_output ~report output
  let publish_fixture ?failure ~repo_root ~parent ~destination_leaf ~routes () =
    let descriptor = os (Os.open_directory_nofollow parent) in
    let publisher = Fun.protect ~finally:(fun () -> ignore (Os.close descriptor)) (fun () ->
        os (Os.open_exclusive_regular_at descriptor (destination_leaf ^ ".publisher.json") 0o600)) in
    Fun.protect ~finally:(fun () -> ignore (Os.close publisher)) (fun () ->
        write_outcome publisher (initial_outcome "RUNNING-UNACCEPTED" []);
        let result = Bundle.For_test.publish_fixture ?failure ~repo_root ~parent ~destination_leaf ~routes () in
        ignore (record_publication ~destination:(Filename.concat parent destination_leaf) ~publisher result);
        require_confirmed result.durability)
end
