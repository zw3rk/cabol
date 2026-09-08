(* Synthetic D1 authorities live only in this non-installed test executable. *)

module Core = Driver_d1_core_testable

type profile_id = Profile_id of string

type slot = {
  id : string;
  kind : Core.slot_kind option;
  output_kind : Core.artifact_kind option;
  cardinality : int;
  leaf : string option;
}

type template_token = Fixed of string | Bound of string

type authority = {
  id : profile_id;
  suffix : string;
  cases : Core.case_class list;
  slots : slot array;
  template : template_token array;
  executable : string;
  digest : string;
  exits : (int * Core.exit_disposition) list;
}

type binding = { slot : slot; values : string array; cwd : string option }
type invocation = { argv : string array; cwd : string option }

let source id = { id; kind=Some Core.Case_source; output_kind=None; cardinality=1; leaf=None }
let file id = { id; kind=Some Core.Root_relative_file; output_kind=None; cardinality=1; leaf=None }
let args id count = { id; kind=Some Core.Whole_tokens; output_kind=None; cardinality=count; leaf=None }
let output ?(kind=Core.Uplc) id leaf =
  { id; kind=Some Core.Private_output; output_kind=Some kind;
    cardinality=1; leaf=Some leaf }

let exits =
  [ 0, Core.Success; 1, Core.Controlled_reject; 2, Core.Evidence_error ]

let compile =
  let source = source "source" and uplc = output "uplc" "contract.uplc"
  and map = output ~kind:Core.Source_map "map" "contract.uplc.map" in
  { id=Profile_id "test.compile"; suffix=".pascard";
    cases=[`Positive; `Negative; `Invalid]; slots=[|source; uplc; map|];
    executable="tool";
    digest=String.make 64 '1'; exits;
    template=[|Fixed "tool"; Fixed "contract"; Fixed "compile";
              Fixed "--validator"; Fixed "Vesting"; Fixed "--source";
              Bound "source"; Fixed "--out"; Bound "uplc";
              Fixed "--map"; Bound "map"|] }

let no_output =
  let source = source "source" in
  { id=Profile_id "test.no-output"; suffix=".pascard";
    cases=[`Positive]; slots=[|source|]; executable="tool";
    digest=String.make 64 'f'; exits;
    template=[|Fixed "tool"; Fixed "check"; Fixed "--source"; Bound "source"|] }

let flagship =
  let source = source "source" and uplc = output "uplc" "flagship.uplc" in
  { id=Profile_id "test.flagship"; suffix=".karda";
    cases=[`Positive; `Negative]; slots=[|source; uplc|]; executable="tool";
    digest=String.make 64 '2'; exits;
    template=[|Fixed "tool"; Fixed "compile"; Fixed "--flagship";
              Fixed "fc03"; Bound "source"; Fixed "-o"; Bound "uplc"|] }

let native =
  let source = source "source" and fixture = file "fixture" in
  { id=Profile_id "test.native"; suffix=".clog";
    cases=[`Positive; `Negative]; slots=[|source; fixture|]; executable="tool";
    digest=String.make 64 '3'; exits;
    template=[|Fixed "tool"; Fixed "--native"; Fixed "bounded-auth";
              Fixed "eval"; Bound "source"; Fixed "--fixture";
              Bound "fixture"|] }

let arguments =
  let source = source "source" and arguments = args "arguments" 2 in
  { id=Profile_id "test.arguments"; suffix=".abas";
    cases=[`Positive]; slots=[|source; arguments|]; executable="tool";
    digest=String.make 64 '4'; exits;
    template=[|Fixed "tool"; Fixed "program"; Fixed "check"; Bound "source";
              Fixed "--argument"; Bound "arguments"|] }

let publish =
  let source = source "source"
  and pretty = output "pretty" "out.uplc"
  and compact = output ~kind:Core.Compact_uplc "compact" "out.compact.uplc"
  and map = output ~kind:Core.Source_map "map" "out.uplc.map"
  and fingerprint = output ~kind:Core.Fingerprint "fingerprint" "out.fingerprint"
  and blueprint = output ~kind:Core.Blueprint "blueprint" "out.blueprint" in
  { id=Profile_id "test.publish"; suffix=".pascard";
    cases=[`Positive; `Invalid];
    slots=[|source; pretty; compact; map; fingerprint; blueprint|];
    executable="tool"; digest=String.make 64 'e'; exits;
    template=[|Fixed "tool"; Fixed "publish"; Fixed "--source";
              Bound "source"; Fixed "--pretty"; Bound "pretty";
              Fixed "--compact"; Bound "compact"; Fixed "--source-map";
              Bound "map"; Fixed "--fingerprint"; Bound "fingerprint";
              Fixed "--blueprint"; Bound "blueprint"|] }

let simple_profile id digest slots template =
  { id=Profile_id id; suffix=".pascard"; cases=[`Positive]; slots;
    template; executable="tool"; digest; exits }

let collision =
  let source = source "source" and left = output "left" "same.uplc"
  and right = output "right" "same.uplc" in
  simple_profile "test.collision" (String.make 64 '5') [|source; left; right|]
    [|Fixed "tool"; Bound "source"; Bound "left"; Bound "right"|]

let bad_contract =
  let source = { (source "source") with kind=None } in
  simple_profile "test.bad-contract" (String.make 64 '6') [|source|]
    [|Fixed "tool"; Bound "source"|]

let bad_slot_id =
  let source = source ".bad" in
  simple_profile "test.bad-slot-id" (String.make 64 '7') [|source|]
    [|Fixed "tool"; Bound ".bad"|]

let bad_cardinality =
  let source = { (source "source") with cardinality=2 } in
  simple_profile "test.bad-cardinality" (String.make 64 '8') [|source|]
    [|Fixed "tool"; Bound "source"|]

let zero_cardinality =
  let source = source "source" and arguments = args "arguments" 0 in
  simple_profile "test.zero-cardinality" (String.make 64 'c') [|source; arguments|]
    [|Fixed "tool"; Bound "source"; Bound "arguments"|]

let bad_leaf =
  let source = source "source" and output = output "uplc" "../escape" in
  simple_profile "test.bad-leaf" (String.make 64 '9') [|source; output|]
    [|Fixed "tool"; Bound "source"; Bound "uplc"|]

let bad_output_kind =
  let source = source "source" in
  let output = { (output "uplc" "out.uplc") with output_kind=None } in
  simple_profile "test.bad-output-kind" (String.make 64 'd') [|source; output|]
    [|Fixed "tool"; Bound "source"; Bound "uplc"|]

let bad_digest =
  let source = source "source" in
  simple_profile "test.bad-digest" "not-a-sha256" [|source|]
    [|Fixed "tool"; Bound "source"|]

let bad_argv_nul =
  let source = source "source" in
  simple_profile "test.bad-argv-nul" (String.make 64 'a') [|source|]
    [|Fixed "tool"; Fixed "bad\000token"; Bound "source"|]

let duplicate_slot =
  let left = source "source" and right = output "source" "out.uplc" in
  simple_profile "test.duplicate-slot" (String.make 64 'b') [|left; right|]
    [|Fixed "tool"; Bound "source"|]

let profiles = [compile; no_output; flagship; native; arguments; publish; collision; bad_contract;
                bad_slot_id; bad_cardinality; bad_leaf; bad_digest;
                bad_argv_nul; duplicate_slot; zero_cardinality; bad_output_kind]

module Authority = struct
  type nonrec profile_id = profile_id
  type nonrec authority = authority
  type nonrec slot = slot
  type nonrec binding = binding
  type nonrec invocation = invocation

  let profile_id_of_string value =
    if List.exists (fun profile -> let Profile_id id = profile.id in String.equal id value) profiles
    then Some (Profile_id value)
    else if Core.is_id value then Some (Profile_id value)
    else None

  let profile_id_to_string (Profile_id value) = value

  let lookup (Profile_id value) =
    List.find_opt (fun profile -> let Profile_id id = profile.id in String.equal id value) profiles

  let source_suffix profile = profile.suffix
  let accepts_case_class profile value = List.mem value profile.cases
  let slots profile = Array.copy profile.slots
  let profile_digest profile = profile.digest
  let slot_id (slot : slot) =
    Core.require_slot_id "invalid-profile-slot-id" "profile.slot" slot.id
    |> Result.to_option
  let slot_kind (slot : slot) = slot.kind
  let slot_output_kind (slot : slot) = slot.output_kind
  let slot_cardinality (slot : slot) = slot.cardinality
  let output_leaf (slot : slot) = slot.leaf
  let classify_exit profile status =
    match List.assoc_opt status profile.exits with
    | Some value -> value
    | None -> Core.Evidence_error
  let executable_token profile = profile.executable

  let bind expected slot values =
    if slot.kind = Some expected && Array.length values = slot.cardinality
    then Some { slot; values=Array.copy values; cwd=None }
    else None

  let case_source_binding slot path = bind Core.Case_source slot [|path|]
  let root_file_binding slot path = bind Core.Root_relative_file slot [|path|]
  let whole_tokens_binding slot values = bind Core.Whole_tokens slot values
  let private_output_binding slot ~route_cwd ~argv_token ~absolute_path =
    if slot.leaf <> Some argv_token
       || Filename.is_relative route_cwd
       || not (String.equal absolute_path (Filename.concat route_cwd argv_token))
    then None
    else
      bind Core.Private_output slot [|argv_token|]
      |> Option.map (fun (binding : binding) -> { binding with cwd=Some route_cwd })

  let instantiate profile case_class bindings =
    if not (accepts_case_class profile case_class)
       || Array.length bindings <> Array.length profile.slots then None
    else
      let table = Hashtbl.create (Array.length bindings) in
      Array.iter (fun binding -> Hashtbl.add table binding.slot.id binding.values) bindings;
      let argv = ref [] in
      let cwd = ref None in
      let ok = ref true in
      Array.iter (fun (binding : binding) ->
          Option.iter (fun directory ->
              match !cwd with
              | None -> cwd := Some directory
              | Some previous when String.equal previous directory -> ()
              | Some _ -> ok := false) binding.cwd) bindings;
      Array.iter (function
          | Fixed token -> argv := token :: !argv
          | Bound id ->
              match Hashtbl.find_opt table id with
              | None -> ok := false
              | Some values ->
                  Array.iter (fun value -> argv := value :: !argv) values)
        profile.template;
      if !ok then Some { argv=Array.of_list (List.rev !argv); cwd= !cwd } else None

  let invocation_argv value = Array.copy value.argv
  let invocation_cwd (value : invocation) = value.cwd
end

module Driver = Core.Make (Authority)

module D1 = struct
  type artifact_kind = Core.artifact_kind
  type exit_disposition = Core.exit_disposition =
    | Success
    | Controlled_reject
    | Evidence_error
  type error = Driver.error

  module Entry = struct
    type t = Driver.entry
    let route_id = Driver.entry_route_id
    let argv = Driver.entry_argv
    let cwd = Driver.entry_cwd
    let route_profile_sha256 = Driver.entry_profile_digest
    let logical_source = Driver.entry_logical_source
    let source_path = Driver.entry_source_path
    let artifact_directory = Driver.entry_artifact_directory
    let outputs = Driver.entry_outputs
    let classify_exit = Driver.entry_classify_exit
  end

  module Plan = struct
    type t = Driver.plan
    let entries = Driver.entries
    let artifact_root = Driver.artifact_root
    let invocation_directory = Driver.invocation_directory
    let revalidate = Driver.revalidate
  end

  let error_code = Driver.error_code
  let error_message = Driver.error_message
end
